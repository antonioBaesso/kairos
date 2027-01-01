/// O widget do sistema. Sem suporte no aparelho, nada acontece.
abstract interface class TelaInicial {
  /// Guarda o que o widget mostra e pede que ele se redesenhe.
  Future<void> mostrar(String resumo);

  /// O endereço que o widget pediu ao abrir o app, uma vez só.
  Future<String?> abertura();

  /// Os toques no widget com o app já aberto.
  Stream<String> get toques;
}
