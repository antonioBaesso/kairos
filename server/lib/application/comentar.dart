import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/armazem_comentarios.dart';
import '../domain/autor.dart';
import '../domain/comentario.dart';
import '../domain/texto_publico.dart';

typedef PaginaDeComentarios = ({
  int total,
  List<Comentario> comentarios,

  /// De onde a próxima página continua. Nulo na última.
  String? proximo,

  /// Os de quem pede, mesmo fora desta página ou ocultos.
  List<Comentario> meus,
});

final class Comentar {
  const Comentar({
    required this._armazem,
    required this._relogio,
    required this._novoId,
  });

  final ArmazemDeComentarios _armazem;
  final Relogio _relogio;
  final String Function() _novoId;

  static const denunciasParaOcultar = 3;
  static const maximoPorPagina = 50;

  Future<Result<PaginaDeComentarios>> listar(
    LugarComentado lugar, {
    required int limite,
    Autor? autor,
    String? depoisDe,
  }) => _armazem.transacao((g) async {
    final lidos = await g.listar(lugar, limite: limite + 1, depoisDe: depoisDe);
    final pagina = lidos.take(limite).toList();
    return Ok((
      total: await g.contarVisiveis(lugar),
      comentarios: pagina,
      proximo: lidos.length > limite ? pagina.last.id : null,
      meus: autor == null ? const [] : await g.dosAutores(lugar, autor.ids),
    ));
  });

  /// [chave] repetida devolve o comentário que o primeiro envio criou.
  Future<Result<({Comentario comentario, bool novo})>> publicar(
    Autor autor,
    LugarComentado lugar,
    TextoPublico publico, {
    required String chave,
  }) => _escrever(autor, (g) async {
    final comentario = Comentario(
      id: _novoId(),
      lugar: lugar,
      autor: autor.id,
      apelido: publico.apelido,
      texto: publico.texto,
      chave: chave,
      criadoEm: _relogio.agora(),
    );
    // O que o aparelho escreveu antes de ir para a conta também conta
    if (autor.aparelhos.isNotEmpty) {
      final antes = await g.dosAutores(lugar, autor.aparelhos);
      if (antes.isNotEmpty) {
        return antes.any((c) => c.chave == chave && _mesmo(c, comentario))
            ? Ok((
                comentario: antes.firstWhere((c) => c.chave == chave),
                novo: false,
              ))
            : const Erro(_jaComentou);
      }
    }
    // O envio repetido pode chegar com o primeiro ainda em andamento: por isso
    // se insere antes de olhar
    if (await g.inserir(comentario)) {
      return Ok((comentario: comentario, novo: true));
    }
    final anterior = await g.daChave({autor.id}, chave);
    if (anterior == null) {
      return const Erro(_jaComentou);
    }
    return _mesmo(anterior, comentario)
        ? Ok((comentario: anterior, novo: false))
        : const Erro(Conflito('este envio já foi usado em outro comentário'));
  });

  Future<Result<Comentario>> editar(
    Autor autor,
    String id,
    TextoPublico publico,
  ) => _doProprio(autor, id, (g, antes) async {
    if (antes.estado == EstadoDoComentario.apagado) return const Erro(_naoHa);
    if (antes.texto == publico.texto && antes.apelido == publico.apelido) {
      return Ok(antes);
    }
    final depois = antes.editado(
      publico.apelido,
      publico.texto,
      _relogio.agora(),
    );
    await g.salvar(depois);
    // A moderação viu outro texto
    await g.esquecerEncerradas(id);
    return Ok(depois);
  });

  /// Repetir depois de uma falha de rede também dá certo.
  Future<Result<void>> apagar(Autor autor, String id) =>
      _doProprio(autor, id, (g, antes) async {
        await g.salvar(antes.apagado());
        return const Ok(null);
      });

  Future<Result<void>> denunciar(
    Autor autor,
    String id,
    MotivoDaDenuncia motivo,
  ) => _escrever(autor, (g) async {
    final comentario = await g.buscar(id);
    if (comentario == null || comentario.estado == EstadoDoComentario.apagado) {
      return const Erro(_naoHa);
    }
    if (autor.escreveu(comentario.autor)) {
      return const Erro(PedidoInvalido('não dá para denunciar o próprio'));
    }
    if (await g.jaDenunciou(id, autor.ids)) return const Ok(null);
    await g.denunciar(id, autor.id, motivo, _relogio.agora());
    if (comentario.estado == EstadoDoComentario.visivel &&
        await g.contarDenuncias(id) >= denunciasParaOcultar) {
      await g.salvar(comentario.noEstado(EstadoDoComentario.oculto));
    }
    return const Ok(null);
  });

  Future<Result<void>> moderar(
    String id,
    Moderacao acao,
  ) => _armazem.transacao((g) async {
    final comentario = await g.buscar(id);
    if (comentario == null || comentario.estado == EstadoDoComentario.apagado) {
      return const Erro(_naoHa);
    }
    await g.salvar(switch (acao) {
      Moderacao.ocultar => comentario.noEstado(EstadoDoComentario.oculto),
      Moderacao.restaurar => comentario.noEstado(EstadoDoComentario.visivel),
      Moderacao.apagar => comentario.apagado(),
    });
    // Senão a próxima denúncia ocultaria de novo o que já foi revisto
    if (acao == Moderacao.restaurar) await g.encerrarDenuncias(id);
    return const Ok(null);
  });

  Future<Result<List<ComentarioDenunciado>>> ocultos() => _armazem.transacao(
    (g) async => Ok(await g.ocultos(limite: maximoPorPagina)),
  );

  /// Um pedido que já estava a caminho não escreve por uma conta excluída.
  Future<Result<T>> _escrever<T>(
    Autor autor,
    Future<Result<T>> Function(ComentariosGuardados) fazer,
  ) => _armazem.transacao(
    (g) async => !autor.ehConta || await g.contaAberta(autor.id)
        ? fazer(g)
        : const Erro(NaoReconhecido('esta conta foi excluída')),
  );

  Future<Result<T>> _doProprio<T>(
    Autor autor,
    String id,
    Future<Result<T>> Function(ComentariosGuardados, Comentario) fazer,
  ) => _escrever(autor, (g) async {
    final comentario = await g.buscar(id);
    if (comentario == null) return const Erro(_naoHa);
    return autor.escreveu(comentario.autor)
        ? fazer(g, comentario)
        : const Erro(Proibido('só quem escreveu pode mudar o comentário'));
  });

  static bool _mesmo(Comentario anterior, Comentario novo) =>
      anterior.estado != EstadoDoComentario.apagado &&
      anterior.lugar == novo.lugar &&
      anterior.texto == novo.texto &&
      anterior.apelido == novo.apelido;

  static const _jaComentou = Conflito('você já comentou neste lugar');
  static const _naoHa = NaoEncontrado('comentário não encontrado');
}
