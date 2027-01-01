/// O que a pessoa disse do convite para entrar, guardado no aparelho.
abstract interface class RepositorioConvite {
  /// Ela pediu para não ver mais. Verdadeiro também se não der para ler: é
  /// melhor não convidar do que insistir com quem já recusou.
  Future<bool> recusado();
  Future<void> recusar();
}
