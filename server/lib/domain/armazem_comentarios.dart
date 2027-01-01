import '../core/result.dart';
import 'comentario.dart';

abstract interface class ArmazemDeComentarios {
  /// Tudo ou nada. Com o banco fora do ar, devolve [ComentariosIndisponiveis].
  Future<Result<T>> transacao<T>(
    Future<Result<T>> Function(ComentariosGuardados guardados) fazer,
  );
}

/// As operações dentro de uma transação. Não conhecem as regras.
abstract interface class ComentariosGuardados {
  /// Os visíveis, do mais novo ao mais antigo, depois do de id [depoisDe].
  Future<List<Comentario>> listar(
    LugarComentado lugar, {
    required int limite,
    String? depoisDe,
  });

  Future<int> contarVisiveis(LugarComentado lugar);

  /// Ninguém mais o muda até o fim da transação.
  Future<Comentario?> buscar(String id);

  /// O que não foi apagado.
  Future<Comentario?> doAutor(LugarComentado lugar, String autor);
  Future<Comentario?> daChave(String autor, String chave);

  /// Falso se a chave já foi usada ou se já há um não apagado do autor no lugar.
  Future<bool> inserir(Comentario comentario);
  Future<void> salvar(Comentario comentario);

  /// A segunda do mesmo autor não muda nada.
  Future<void> denunciar(
    String id,
    String autor,
    MotivoDaDenuncia motivo,
    DateTime agora,
  );

  /// Só as que a moderação ainda não viu.
  Future<int> contarDenuncias(String id);
  Future<void> encerrarDenuncias(String id);

  /// Quem fez uma já encerrada pode denunciar de novo.
  Future<void> esquecerEncerradas(String id);
  Future<List<ComentarioDenunciado>> ocultos({required int limite});
}
