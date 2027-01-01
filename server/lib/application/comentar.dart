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

  /// O de quem pede, mesmo fora desta página ou oculto.
  Comentario? meu,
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
      meu: autor == null ? null : await g.doAutor(lugar, autor.id),
    ));
  });

  /// [chave] repetida devolve o comentário que o primeiro envio criou.
  Future<Result<({Comentario comentario, bool novo})>> publicar(
    Autor autor,
    LugarComentado lugar,
    TextoPublico publico, {
    required String chave,
  }) => _armazem.transacao((g) async {
    final comentario = Comentario(
      id: _novoId(),
      lugar: lugar,
      autor: autor.id,
      apelido: publico.apelido,
      texto: publico.texto,
      chave: chave,
      criadoEm: _relogio.agora(),
    );
    // O envio repetido pode chegar com o primeiro ainda em andamento: por isso
    // se insere antes de olhar
    if (await g.inserir(comentario)) {
      return Ok((comentario: comentario, novo: true));
    }
    final anterior = await g.daChave(autor.id, chave);
    if (anterior == null) {
      return const Erro(Conflito('você já comentou neste lugar'));
    }
    return anterior.estado != EstadoDoComentario.apagado &&
            anterior.lugar == lugar &&
            anterior.texto == publico.texto &&
            anterior.apelido == publico.apelido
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
  ) => _armazem.transacao((g) async {
    final comentario = await g.buscar(id);
    if (comentario == null || comentario.estado == EstadoDoComentario.apagado) {
      return const Erro(_naoHa);
    }
    if (comentario.autor == autor.id) {
      return const Erro(PedidoInvalido('não dá para denunciar o próprio'));
    }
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

  Future<Result<T>> _doProprio<T>(
    Autor autor,
    String id,
    Future<Result<T>> Function(ComentariosGuardados, Comentario) fazer,
  ) => _armazem.transacao((g) async {
    final comentario = await g.buscar(id);
    if (comentario == null) return const Erro(_naoHa);
    return comentario.autor == autor.id
        ? fazer(g, comentario)
        : const Erro(Proibido('só quem escreveu pode mudar o comentário'));
  });

  static const _naoHa = NaoEncontrado('comentário não encontrado');
}
