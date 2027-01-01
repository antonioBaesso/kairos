import '../core/result.dart';

/// De que conta é cada aparelho, e que contas foram excluídas. Vinculado, ele não prova mais nada sozinho.
abstract interface class Vinculos {
  /// Nulo se a conta foi excluída.
  Future<Result<Set<String>?>> aparelhosDa(String conta);
}
