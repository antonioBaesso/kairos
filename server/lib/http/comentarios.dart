import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../application/comentar.dart';
import '../application/excluir_conta.dart';
import '../application/vincular_aparelho.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../core/segredo.dart';
import '../domain/autor.dart';
import '../domain/comentario.dart';
import 'corpo_comentarios.dart';
import 'intermediarios.dart';

typedef ServicoDeComentarios = ({
  Comentar comentar,
  Autores autores,
  RegistroDeAparelhos aparelhos,
  VincularAparelho vincular,
  ExcluirConta excluir,

  /// Nulo desliga a moderação por HTTP.
  String? segredoDaModeracao,
});

typedef LimitesDeComentarios = ({
  int escritasPorMinutoDoIp,
  int escritasPorHoraDoAutor,
  int aparelhosPorDiaDoIp,
});

/// Publicar, ler, denunciar e moderar. Sem [servico], tudo responde 503.
final class RotasDeComentarios {
  RotasDeComentarios(
    this._servico, {
    required Relogio relogio,
    this._cabecalhoIp,
    LimitesDeComentarios limites = (
      escritasPorMinutoDoIp: 20,
      escritasPorHoraDoAutor: 30,
      aparelhosPorDiaDoIp: 20,
    ),
  }) : _doIp = Limitador(relogio, maximo: limites.escritasPorMinutoDoIp),
       _doAutor = Limitador(
         relogio,
         maximo: limites.escritasPorHoraDoAutor,
         janela: const Duration(hours: 1),
       ),
       _aparelhosDoIp = Limitador(
         relogio,
         maximo: limites.aparelhosPorDiaDoIp,
         janela: const Duration(days: 1),
       );

  final ServicoDeComentarios? _servico;
  final String? _cabecalhoIp;
  final Limitador _doIp;
  final Limitador _doAutor;

  /// Três identidades ocultam um comentário: criá-las não pode ser de graça.
  final Limitador _aparelhosDoIp;

  /// Como aparecem no log, sem o lugar nem o comentário.
  static const rotas = {
    'POST /v1/aparelhos',
    'GET /v1/aparelhos/eu',
    'POST /v1/conta/aparelhos',
    'DELETE /v1/conta',
    'GET /v1/lugares/<fonte>/<id>/comentarios',
    'POST /v1/lugares/<fonte>/<id>/comentarios',
    'PUT /v1/comentarios/<id>',
    'DELETE /v1/comentarios/<id>',
    'POST /v1/comentarios/<id>/denuncias',
    'GET /v1/moderacao/comentarios',
    'POST /v1/moderacao/comentarios/<id>',
  };

  void ligar(Router v1) => v1
    ..post('/aparelhos', _com(_registrar))
    ..get('/aparelhos/eu', _com(_contar))
    ..post('/conta/aparelhos', _comAutor(_vincular))
    ..delete('/conta', _comAutor(_excluir, mesmoExcluida: true))
    ..get(
      '/lugares/<fonte>/<id>/comentarios',
      (Request p, String fonte, String id) =>
          _com((s, p) => _listar(s, p, fonte, id))(p),
    )
    ..post(
      '/lugares/<fonte>/<id>/comentarios',
      (Request p, String fonte, String id) =>
          _comAutor((s, p, a) => _publicar(s, p, a, fonte, id))(p),
    )
    ..put(
      '/comentarios/<id>',
      (Request p, String id) => _comAutor((s, p, a) => _editar(s, p, a, id))(p),
    )
    ..delete(
      '/comentarios/<id>',
      (Request p, String id) => _comAutor(
        (s, _, a) async => _semCorpo(await s.comentar.apagar(a, id)),
      )(p),
    )
    ..post(
      '/comentarios/<id>/denuncias',
      (Request p, String id) =>
          _comAutor((s, p, a) => _denunciar(s, p, a, id))(p),
    )
    ..get('/moderacao/comentarios', _comModeracao((s, _) => _ocultos(s)))
    ..post(
      '/moderacao/comentarios/<id>',
      (Request p, String id) => _comModeracao((s, p) => _moderar(s, p, id))(p),
    );

  Future<Response> _registrar(ServicoDeComentarios s, Request pedido) async {
    final falta = _aparelhosDoIp.contar(ipDoPedido(pedido, _cabecalhoIp));
    if (falta != null) return respostaDemais(falta);
    return _json(
      await s.aparelhos.registrar(),
      (credencial) => {'credencial': credencial},
      status: 201,
    );
  }

  Future<Response> _contar(ServicoDeComentarios s, Request pedido) async =>
      _json(
        await s.vincular.contar(_credencial(pedido)),
        (quantos) => {'comentarios': quantos},
      );

  Future<Response> _vincular(
    ServicoDeComentarios s,
    Request pedido,
    Autor conta,
  ) async => switch (await lerAparelho(pedido)) {
    Erro(:final falha) => respostaFalha(falha),
    Ok(valor: final credencial) => _json(
      await s.vincular.vincular(conta, credencial),
      (quantos) => {'comentarios': quantos},
    ),
  };

  Future<Response> _excluir(
    ServicoDeComentarios s,
    Request _,
    Autor conta,
  ) async => conta.ehConta && !conta.entrouHaPouco
      ? respostaFalha(
          const SenhaNecessaria('digite a senha de novo para excluir a conta'),
        )
      : _semCorpo(await s.excluir.excluir(conta));

  Future<Response> _listar(
    ServicoDeComentarios s,
    Request pedido,
    String fonte,
    String id,
  ) async {
    final consulta = pedido.url.queryParameters;
    final limite = int.tryParse(consulta['limite'] ?? '20');
    if (limite == null || limite < 1 || limite > Comentar.maximoPorPagina) {
      return respostaErro(
        400,
        'limite deve ser um inteiro de 1 a ${Comentar.maximoPorPagina}',
      );
    }
    switch (LugarComentado.ler(fonte, id)) {
      case Erro(:final falha):
        return respostaFalha(falha);
      case Ok(valor: final lugar):
        // Ler não exige identidade: a de um aparelho que não vale é como
        // nenhuma, e a de uma conta pede para renovar
        final Autor? autor;
        switch (await _quem(s, pedido)) {
          case Erro(:final falha):
            return respostaFalha(falha);
          case Ok(valor: Autor(excluida: true)):
            return respostaFalha(const ContaExcluida());
          case Ok(:final valor):
            autor = valor;
        }
        return _json(
          await s.comentar.listar(
            lugar,
            limite: limite,
            autor: autor,
            depoisDe: consulta['depois'],
          ),
          (p) => {
            'total': p.total,
            'comentarios': [
              for (final c in p.comentarios) escreverComentario(c, autor),
            ],
            'proximo': p.proximo,
            // Os apps de antes das contas só conhecem um
            'meu': switch (p.meus.firstOrNull) {
              final meu? => escreverComentario(meu, autor),
              null => null,
            },
            'meus': [for (final c in p.meus) escreverComentario(c, autor)],
          },
        );
    }
  }

  Future<Response> _publicar(
    ServicoDeComentarios s,
    Request pedido,
    Autor autor,
    String fonte,
    String id,
  ) async {
    final chave = pedido.headers['idempotency-key'] ?? '';
    if (!RegExp(r'^[A-Za-z0-9_-]{16,64}$').hasMatch(chave)) {
      return respostaErro(
        400,
        'Idempotency-Key deve ter de 16 a 64 letras, números, _ ou -',
      );
    }
    switch (LugarComentado.ler(fonte, id)) {
      case Erro(:final falha):
        return respostaFalha(falha);
      case Ok(valor: final lugar):
        return switch (await lerTexto(pedido)) {
          Erro(:final falha) => respostaFalha(falha),
          Ok(valor: final publico) => switch (await s.comentar.publicar(
            autor,
            lugar,
            publico,
            chave: chave,
          )) {
            Erro(:final falha) => respostaFalha(falha),
            Ok(:final valor) => respostaJson(
              valor.novo ? 201 : 200,
              escreverComentario(valor.comentario, autor),
            ),
          },
        };
    }
  }

  Future<Response> _editar(
    ServicoDeComentarios s,
    Request pedido,
    Autor autor,
    String id,
  ) async => switch (await lerTexto(pedido)) {
    Erro(:final falha) => respostaFalha(falha),
    Ok(valor: final publico) => _json(
      await s.comentar.editar(autor, id, publico),
      (c) => escreverComentario(c, autor),
    ),
  };

  Future<Response> _denunciar(
    ServicoDeComentarios s,
    Request pedido,
    Autor autor,
    String id,
  ) async => switch (await lerNome(
    pedido,
    'motivo',
    MotivoDaDenuncia.values.asNameMap(),
  )) {
    Erro(:final falha) => respostaFalha(falha),
    Ok(valor: final motivo) => _semCorpo(
      await s.comentar.denunciar(autor, id, motivo),
    ),
  };

  Future<Response> _ocultos(ServicoDeComentarios s) async => _json(
    await s.comentar.ocultos(),
    (ocultos) => {
      'comentarios': [
        for (final o in ocultos)
          {
            ...escreverComentario(o.comentario, null),
            'lugar': '${o.comentario.lugar.fonte}/${o.comentario.lugar.id}',
            'denuncias': {
              for (final MapEntry(:key, :value) in o.motivos.entries)
                key.name: value,
            },
          },
      ],
    },
  );

  Future<Response> _moderar(
    ServicoDeComentarios s,
    Request pedido,
    String id,
  ) async =>
      switch (await lerNome(pedido, 'acao', Moderacao.values.asNameMap())) {
        Erro(:final falha) => respostaFalha(falha),
        Ok(valor: final acao) => _semCorpo(await s.comentar.moderar(id, acao)),
      };

  Future<Response> Function(Request) _com(
    Future<Response> Function(ServicoDeComentarios, Request) fazer,
  ) =>
      (pedido) async => _servico == null
      ? respostaErro(503, 'os comentários estão desligados')
      : fazer(_servico, pedido);

  Future<Response> Function(Request) _comAutor(
    Future<Response> Function(ServicoDeComentarios, Request, Autor) fazer, {
    bool mesmoExcluida = false,
  }) => _com((s, pedido) async {
    final faltaIp = _doIp.contar(ipDoPedido(pedido, _cabecalhoIp));
    if (faltaIp != null) return respostaDemais(faltaIp);
    switch (await _quem(s, pedido)) {
      case Erro(:final falha):
        return respostaFalha(falha);
      case Ok(valor: null):
        return respostaFalha(_naoReconhecido);
      case Ok(valor: final autor?):
        // Excluir não exige e-mail confirmado, e repetir dá no mesmo
        if (autor.excluida && !mesmoExcluida) {
          return respostaFalha(const ContaExcluida());
        }
        if (!autor.confirmado && !mesmoExcluida) {
          return respostaFalha(
            const EmailNaoConfirmado('confirme o seu e-mail para escrever'),
          );
        }
        // Quem comentou demais ainda pode ir embora
        final falta = mesmoExcluida ? null : _doAutor.contar(autor.id);
        return falta == null ? fazer(s, pedido, autor) : respostaDemais(falta);
    }
  });

  /// Sem segredo configurado, as rotas não existem.
  Future<Response> Function(Request) _comModeracao(
    Future<Response> Function(ServicoDeComentarios, Request) fazer,
  ) => (pedido) async {
    final segredo = _servico?.segredoDaModeracao;
    if (segredo == null) return respostaErro(404, 'endereço não encontrado');
    final falta = _doIp.contar(ipDoPedido(pedido, _cabecalhoIp));
    if (falta != null) return respostaDemais(falta);
    return iguaisEmTempoFixo(segredo, _credencial(pedido))
        ? fazer(_servico!, pedido)
        : respostaFalha(const NaoReconhecido('segredo não reconhecido'));
  };

  /// Quem entrou numa conta sem levar para ela o que escreveu antes continua
  /// cuidando disso: a credencial do aparelho vem à parte.
  static Future<Result<Autor?>> _quem(
    ServicoDeComentarios s,
    Request pedido,
  ) async {
    final r = await s.autores.reconhecer(_credencial(pedido));
    final credencial = pedido.headers['x-aparelho'] ?? '';
    if (r case Ok(valor: final conta?)
        when conta.ehConta && credencial.isNotEmpty) {
      return switch (await s.aparelhos.conferir(credencial)) {
        Ok(valor: (:final id, conta: null)) => Ok(conta.noAparelho(id)),
        Ok() => r,
        Erro(:final falha) => Erro(falha),
      };
    }
    return r;
  }

  static const _naoReconhecido = NaoReconhecido('identidade não reconhecida');

  static String _credencial(Request pedido) {
    final cabecalho = pedido.headers['authorization'] ?? '';
    return cabecalho.startsWith('Bearer ') ? cabecalho.substring(7).trim() : '';
  }

  static Response _json<T>(
    Result<T> r,
    Object? Function(T) escrever, {
    int status = 200,
  }) => switch (r) {
    Ok(:final valor) => respostaJson(status, escrever(valor)),
    Erro(:final falha) => respostaFalha(falha),
  };

  static Response _semCorpo(Result<void> r) => switch (r) {
    Ok() => Response(204),
    Erro(:final falha) => respostaFalha(falha),
  };
}
