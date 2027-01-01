/// Põe o que foi ditado depois do que já estava escrito. Se passar de [limite],
/// corta o ditado na última palavra que cabe: o rascunho nunca se perde.
String juntarDitado(String rascunho, String ditado, {required int limite}) {
  final antes = rascunho.trimRight();
  final novo = ditado.trim();
  if (novo.isEmpty) return rascunho;
  final junto = antes.isEmpty ? novo : '$antes $novo';
  if (junto.length <= limite) return junto;
  final palavra = junto.lastIndexOf(RegExp(r'\s'), limite);
  return palavra <= antes.length && antes.isNotEmpty || palavra <= 0
      ? rascunho
      : junto.substring(0, palavra).trimRight();
}
