const _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _semAcento = 'aaaaaeeeeiiiiooooouuuucn';

/// Minúsculas, sem acento e sem espaços sobrando. Serve para comparar textos.
String simplificar(String texto) {
  final saida = StringBuffer();
  for (final letra in texto.toLowerCase().trim().split('')) {
    final i = _comAcento.indexOf(letra);
    saida.write(i < 0 ? letra : _semAcento[i]);
  }
  return saida.toString().replaceAll(RegExp(r'\s+'), ' ');
}
