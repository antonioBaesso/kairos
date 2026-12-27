/// Texto vindo de fora, em uma linha e com tamanho razoável. Nulo se vazio.
String? textoExterno(Object? valor, {int maximo = 120}) {
  if (valor is! String) return null;
  final limpo = valor.replaceAll(RegExp(r'[\s\x00-\x1f\x7f]+'), ' ').trim();
  if (limpo.isEmpty) return null;
  return limpo.runes.length <= maximo
      ? limpo
      : '${String.fromCharCodes(limpo.runes.take(maximo - 1))}…';
}
