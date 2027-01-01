import 'package:kairos/core/result.dart';

/// A conta de quem escreve, para quem entrou numa. Ligado em `app/`.
abstract interface class ContaDeQuemComenta {
  /// Prova ao servidor de quem é o pedido. Nula para quem não entrou: aí vale a
  /// identidade do aparelho. Falha se há uma conta, mas não deu para provar.
  Future<Result<String>?> token({bool novo = false});

  /// O servidor recusou até o token renovado: a sessão acabou.
  Future<void> recusada();
}

final class NinguemNaConta implements ContaDeQuemComenta {
  const NinguemNaConta();

  @override
  Future<Result<String>?> token({bool novo = false}) async => null;

  @override
  Future<void> recusada() async {}
}
