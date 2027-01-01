import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kairos/core/pedido_http.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';

import '../domain/comentario.dart';
import '../domain/conta_de_quem_comenta.dart';
import '../domain/repositorio_comentarios.dart';
import 'credencial.dart';
import 'json_comentarios.dart';

/// Os comentários no servidor do Kairos. Quem entrou numa conta escreve por ela.
/// Para os outros, a identidade do aparelho nasce na primeira vez que a pessoa
/// escreve ou denuncia; ler não cria nenhuma.
final class ComentariosServidor implements RepositorioComentarios {
  ComentariosServidor(
    this._cliente,
    this._api,
    this._cofre,
    this._relogio, [
    this._conta = const NinguemNaConta(),
  ]);

  final http.Client _cliente;
  final Uri _api;
  final CofreDaCredencial _cofre;
  final Relogio _relogio;
  final ContaDeQuemComenta _conta;
  Future<Result<String>>? _criando;

  static const _espera = Duration(seconds: 20);

  @override
  Future<Result<PaginaDeComentarios>> ler(
    String lugar, {
    String? depoisDe,
  }) => _comLugar(lugar, (caminho) async {
    var pediu = false;
    Future<Result<PaginaDeComentarios>> pedir(_Prova? quem) {
      pediu = true;
      return _pedir(
        'GET',
        caminho,
        quem: quem,
        consulta: {'depois': ?depoisDe},
        ler: (json) => lerPagina(json, _relogio.agora()),
      );
    }

    // Sem provar quem é ainda dá para ler, só não se sabe qual é o da pessoa
    switch (await _pelaConta(pedir)) {
      case null:
        return pedir(switch (await _cofre.ler()) {
          Ok(valor: final credencial?) => (
            principal: credencial,
            aparelho: null,
          ),
          _ => null,
        });
      // Nem chegou a ser pedido: faltou só a prova da conta
      case Erro() when !pediu:
        return pedir(null);
      case Erro(falha: FalhaComentarios(:final motivo))
          when motivo != MotivoSemComentario.semConexao &&
              motivo != MotivoSemComentario.demais:
        return pedir(null);
      case final r:
        return r;
    }
  });

  @override
  Future<Result<Comentario>> publicar(
    String lugar,
    TextoPublico publico, {
    required String chave,
  }) => _comLugar(
    lugar,
    (caminho) => _identificado(
      (quem) => _pedir(
        'POST',
        caminho,
        quem: quem,
        chave: chave,
        json: _texto(publico),
        ler: lerComentario,
      ),
    ),
  );

  @override
  Future<Result<Comentario>> editar(String id, TextoPublico publico) =>
      _comoAutor(
        (quem) => _pedir(
          'PUT',
          'comentarios/$id',
          quem: quem,
          json: _texto(publico),
          ler: lerComentario,
        ),
      );

  @override
  Future<Result<void>> apagar(String id) => _comoAutor(
    (quem) => _pedir('DELETE', 'comentarios/$id', quem: quem, ler: (_) {}),
  );

  @override
  Future<Result<void>> denunciar(String id, MotivoDaDenuncia motivo) =>
      _identificado(
        (quem) => _pedir(
          'POST',
          'comentarios/$id/denuncias',
          quem: quem,
          json: {'motivo': motivo.name},
          ler: (_) {},
        ),
      );

  @override
  Future<Result<int>> noAparelho() async {
    switch (await _cofre.ler()) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Ok(0);
      case Ok(valor: final credencial?):
        final r = await _pedir(
          'GET',
          'aparelhos/eu',
          quem: (principal: credencial, aparelho: null),
          ler: _lerQuantos,
        );
        // Já foi levado, e a resposta se perdeu
        return r is Erro<int> && r.falha is _NaoReconhecida ? const Ok(0) : r;
    }
  }

  /// A credencial só sai do cofre depois que o servidor confirma.
  @override
  Future<Result<int>> levarParaConta() async {
    switch (await _cofre.ler()) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Ok(0);
      case Ok(valor: final credencial?):
        final r = await _pelaConta(
          (quem) => _pedir(
            'POST',
            'conta/aparelhos',
            quem: quem,
            json: {'credencial': credencial},
            ler: _lerQuantos,
          ),
        );
        switch (r) {
          case null:
            return const Erro(
              FalhaComentarios(MotivoSemComentario.sessaoTerminou),
            );
          // Aqui estes dois falam do aparelho, e não de um comentário
          case Erro(
            falha: FalhaComentarios(
              motivo: MotivoSemComentario.jaComentou ||
                  MotivoSemComentario.naoExiste,
            ),
          ):
            return const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr));
          case Ok():
            await _cofre.apagar();
            return r;
          case Erro():
            return r;
        }
    }
  }

  @override
  Future<Result<void>> apagarOsDaConta() async =>
      await _pelaConta(
        (quem) => _pedir('DELETE', 'conta', quem: quem, ler: (_) {}),
      ) ??
      const Erro(FalhaComentarios(MotivoSemComentario.sessaoTerminou));

  static int _lerQuantos(Object? json) => switch (json) {
    {'comentarios': final int quantos} => quantos,
    _ => throw const FormatException('comentarios'),
  };

  static Map<String, String> _texto(TextoPublico p) => {
    'apelido': p.apelido,
    'texto': p.texto,
  };

  /// "osm-n123" fica em `lugares/osm/n123`.
  Future<Result<T>> _comLugar<T>(
    String lugar,
    Future<Result<T>> Function(String caminho) fazer,
  ) {
    final corte = lugar.indexOf('-');
    return corte < 1
        ? Future.value(
            const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr)),
          )
        : fazer(
            'lugares/${Uri.encodeComponent(lugar.substring(0, corte))}/'
            '${Uri.encodeComponent(lugar.substring(corte + 1))}/comentarios',
          );
  }

  /// Nulo para quem não entrou numa conta. Um token recusado é renovado uma vez
  /// só; recusado de novo, a sessão acabou.
  Future<Result<T>?> _pelaConta<T>(
    Future<Result<T>> Function(_Prova quem) fazer,
  ) async {
    for (final novo in [false, true]) {
      switch (await _conta.token(novo: novo)) {
        case null:
          return null;
        case Erro(:final falha):
          return Erro(falha);
        case Ok(valor: final token):
          final r = await fazer((
            principal: token,
            // O que foi escrito antes de entrar continua sendo da pessoa
            aparelho: switch (await _cofre.ler()) {
              Ok(:final valor) => valor,
              Erro() => null,
            },
          ));
          if (r case Erro(falha: _NaoReconhecida())) continue;
          // O token pode ser de antes de confirmar o e-mail ou a senha
          if (r case Erro(falha: _faltaConfirmar || _faltaSenha || _excluida)
              when !novo) {
            continue;
          }
          return r;
      }
    }
    await _conta.recusada();
    return const Erro(FalhaComentarios(MotivoSemComentario.sessaoTerminou));
  }

  /// Uma identidade nova não seria a de quem escreveu: aqui não se cria outra.
  Future<Result<T>> _comoAutor<T>(
    Future<Result<T>> Function(_Prova quem) fazer,
  ) async {
    if (await _pelaConta(fazer) case final r?) return r;
    const semDireito = FalhaComentarios(MotivoSemComentario.semDireito);
    switch (await _cofre.ler()) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Erro(semDireito);
      case Ok(valor: final credencial?):
        final r = await fazer((principal: credencial, aparelho: null));
        return switch (r) {
          Erro(falha: _NaoReconhecida()) => const Erro(semDireito),
          _ => r,
        };
    }
  }

  Future<Result<T>> _identificado<T>(
    Future<Result<T>> Function(_Prova quem) fazer,
  ) async {
    if (await _pelaConta(fazer) case final r?) return r;
    for (var tentativa = 0; ; tentativa++) {
      switch (await _credencial()) {
        case Erro(:final falha):
          return Erro(falha);
        case Ok(valor: final credencial):
          final r = await fazer((principal: credencial, aparelho: null));
          if (r case Erro(falha: _NaoReconhecida())) {
            // O servidor perdeu a identidade: começa outra, uma vez só
            await _cofre.apagar();
            if (tentativa == 0) continue;
            return const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr));
          }
          return r;
      }
    }
  }

  Future<Result<String>> _credencial() async {
    switch (await _cofre.ler()) {
      case Ok(valor: final guardada?):
        return Ok(guardada);
      case Erro(:final falha):
        return Erro(falha);
      case Ok():
    }
    // Dois envios juntos não criam duas identidades
    return _criando ??= _criar().whenComplete(() => _criando = null);
  }

  Future<Result<String>> _criar() async {
    final r = await _pedir(
      'POST',
      'aparelhos',
      ler: (json) => switch (json) {
        {'credencial': final String credencial} => credencial,
        _ => throw const FormatException('credencial'),
      },
    );
    // Sem guardar, a pessoa não poderia mais editar nem apagar
    return switch (r) {
      Ok(:final valor) when !await _cofre.guardar(valor) => Erro(
        FalhaComentarios(MotivoSemComentario.foraDoAr),
      ),
      _ => r,
    };
  }

  Future<Result<T>> _pedir<T>(
    String metodo,
    String caminho, {
    required T Function(Object? json) ler,
    _Prova? quem,
    String? chave,
    Map<String, String> consulta = const {},
    Object? json,
  }) async {
    try {
      final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
      final r = await pedirComPrazo(
        _cliente,
        metodo,
        Uri.parse('${_api.replace(path: base)}v1/$caminho')
            .replace(queryParameters: consulta.isEmpty ? null : consulta),
        prazo: _espera,
        json: json,
        cabecalhos: {
          if (quem != null) 'authorization': 'Bearer ${quem.principal}',
          'x-aparelho': ?quem?.aparelho,
          'idempotency-key': ?chave,
        },
      );
      final Result<T> lido = switch (r.statusCode) {
        204 => Ok(ler(null)),
        >= 200 && < 300 => Ok(ler(jsonDecode(utf8.decode(r.bodyBytes)))),
        401 when r.body.contains('"conta_excluida"') => const Erro(_excluida),
        401 => const Erro(_NaoReconhecida()),
        403 when r.body.contains('"senha_necessaria"') => const Erro(
          _faltaSenha,
        ),
        403 when r.body.contains('"email_nao_confirmado"') => const Erro(
          _faltaConfirmar,
        ),
        final status => Erro(FalhaComentarios(_motivo(status))),
      };
      return lido;
    } on FormatException {
      return const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr));
    } on Exception {
      return const Erro(FalhaComentarios(MotivoSemComentario.semConexao));
    }
  }

  static const _faltaConfirmar = FalhaComentarios(
    MotivoSemComentario.emailNaoConfirmado,
  );

  static const _excluida = FalhaComentarios(MotivoSemComentario.contaExcluida);

  static const _faltaSenha = FalhaComentarios(
    MotivoSemComentario.sessaoTerminou,
  );

  static MotivoSemComentario _motivo(int status) => switch (status) {
    400 => MotivoSemComentario.recusado,
    403 => MotivoSemComentario.semDireito,
    404 => MotivoSemComentario.naoExiste,
    409 => MotivoSemComentario.jaComentou,
    429 => MotivoSemComentario.demais,
    _ => MotivoSemComentario.foraDoAr,
  };
}

/// O token da conta, com a credencial do aparelho se houver, ou só ela.
typedef _Prova = ({String principal, String? aparelho});

final class _NaoReconhecida extends Falha {
  const _NaoReconhecida() : super('identidade não reconhecida');
}
