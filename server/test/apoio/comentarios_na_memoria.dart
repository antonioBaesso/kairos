import 'dart:async';

import 'package:server/core/result.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/armazem_comentarios.dart';
import 'package:server/domain/comentario.dart';

/// Uma transação por vez, como o banco faz com a mesma linha.
final class ComentariosNaMemoria
    implements ArmazemDeComentarios, HashesDeAparelhos, ComentariosGuardados {
  final comentarios = <String, Comentario>{};
  final denuncias =
      <(String, String), ({MotivoDaDenuncia motivo, bool encerrada})>{};
  final hashes = <String, String>{};
  bool foraDoAr = false;
  Future<void> _fila = Future.value();

  static const _falha = Erro<Never>(ComentariosIndisponiveis('fora do ar'));

  @override
  Future<Result<T>> transacao<T>(
    Future<Result<T>> Function(ComentariosGuardados guardados) fazer,
  ) {
    final r = _fila.then<Result<T>>((_) => foraDoAr ? _falha : fazer(this));
    _fila = r.then((_) {}, onError: (_) {});
    return r;
  }

  @override
  Future<Result<void>> guardar(String id, String hash, DateTime agora) async {
    if (foraDoAr) return _falha;
    hashes[id] = hash;
    return const Ok(null);
  }

  @override
  Future<Result<String?>> ler(String id) async =>
      foraDoAr ? _falha : Ok(hashes[id]);

  Iterable<Comentario> _visiveis(LugarComentado lugar) => comentarios.values
      .where((c) => c.lugar == lugar && c.estado == EstadoDoComentario.visivel);

  static int _maisNovo(Comentario a, Comentario b) {
    final data = b.criadoEm.compareTo(a.criadoEm);
    return data != 0 ? data : b.id.compareTo(a.id);
  }

  @override
  Future<List<Comentario>> listar(
    LugarComentado lugar, {
    required int limite,
    String? depoisDe,
  }) async {
    final marco = comentarios[depoisDe];
    if (depoisDe != null && marco?.lugar != lugar) return [];
    final todos = _visiveis(lugar).toList()..sort(_maisNovo);
    return todos
        .where((c) => marco == null || _maisNovo(marco, c) < 0)
        .take(limite)
        .toList();
  }

  @override
  Future<int> contarVisiveis(LugarComentado lugar) async =>
      _visiveis(lugar).length;

  @override
  Future<Comentario?> buscar(String id) async => comentarios[id];

  @override
  Future<Comentario?> doAutor(LugarComentado lugar, String autor) async =>
      comentarios.values
          .where(
            (c) =>
                c.lugar == lugar &&
                c.autor == autor &&
                c.estado != EstadoDoComentario.apagado,
          )
          .firstOrNull;

  @override
  Future<Comentario?> daChave(String autor, String chave) async => comentarios
      .values
      .where((c) => c.autor == autor && c.chave == chave)
      .firstOrNull;

  @override
  Future<bool> inserir(Comentario c) async {
    if (await daChave(c.autor, c.chave) != null ||
        await doAutor(c.lugar, c.autor) != null) {
      return false;
    }
    comentarios[c.id] = c;
    return true;
  }

  @override
  Future<void> salvar(Comentario c) async => comentarios[c.id] = c;

  @override
  Future<void> denunciar(
    String id,
    String autor,
    MotivoDaDenuncia motivo,
    DateTime agora,
  ) async => denuncias.putIfAbsent((
    id,
    autor,
  ), () => (motivo: motivo, encerrada: false));

  Iterable<MotivoDaDenuncia> _abertas(String id) => denuncias.entries
      .where((d) => d.key.$1 == id && !d.value.encerrada)
      .map((d) => d.value.motivo);

  @override
  Future<int> contarDenuncias(String id) async => _abertas(id).length;

  @override
  Future<void> encerrarDenuncias(String id) async => denuncias.updateAll(
    (chave, d) => chave.$1 == id ? (motivo: d.motivo, encerrada: true) : d,
  );

  @override
  Future<void> esquecerEncerradas(String id) async =>
      denuncias.removeWhere((chave, d) => chave.$1 == id && d.encerrada);

  @override
  Future<List<ComentarioDenunciado>> ocultos({required int limite}) async {
    final todos =
        comentarios.values
            .where((c) => c.estado == EstadoDoComentario.oculto)
            .toList()
          ..sort(_maisNovo);
    return [
      for (final c in todos.take(limite))
        ComentarioDenunciado(c, {
          for (final m in MotivoDaDenuncia.values)
            if (_abertas(c.id).contains(m))
              m: _abertas(c.id).where((x) => x == m).length,
        }),
    ];
  }
}
