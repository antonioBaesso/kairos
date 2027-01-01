import '../core/result.dart';

/// De que conta é cada aparelho. Vinculado, ele não prova mais nada sozinho.
abstract interface class Vinculos {
  Future<Result<Set<String>>> aparelhosDa(String conta);
}
