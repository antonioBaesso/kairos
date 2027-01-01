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

  /// Os não apagados, do mais novo ao mais antigo. Quem levou comentários de
  /// aparelhos para a conta pode ter mais de um no lugar.
  Future<List<Comentario>> dosAutores(
    LugarComentado lugar,
    Set<String> autores,
  );
  Future<Comentario?> daChave(Set<String> autores, String chave);

  /// Os não apagados, em todos os lugares.
  Future<int> contarDoAutor(String autor);

  /// Põe o aparelho na conta, se ele não está em nenhuma. Devolve em qual ficou.
  Future<String> vincular(String aparelho, String conta, DateTime agora);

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

  /// Falso se a conta foi excluída. Até o fim da transação, ninguém a exclui nem
  /// escreve por ela.
  Future<bool> contaAberta(String conta);

  /// Tudo o que a conta e os aparelhos dela escreveram e não apagaram.
  Future<List<Comentario>> daConta(String conta);

  /// Apaga os aparelhos da conta, tira a autoria das denúncias dela, que
  /// continuam valendo, e lembra que foi excluída. Esquece as excluídas antes de
  /// [esquecer].
  Future<void> fecharConta(
    String conta,
    DateTime agora, {
    required DateTime esquecer,
  });

  Future<bool> jaDenunciou(String id, Set<String> autores);

  /// Quantas pessoas: a conta e os aparelhos dela são uma só. Só as que a
  /// moderação ainda não viu.
  Future<int> contarDenuncias(String id);
  Future<void> encerrarDenuncias(String id);

  /// Quem fez uma já encerrada pode denunciar de novo.
  Future<void> esquecerEncerradas(String id);
  Future<List<ComentarioDenunciado>> ocultos({required int limite});
}
