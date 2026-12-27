/// Minúsculas, sem acentos nem pontuação, para comparar nomes.
String simplificar(String texto) => texto
    .toLowerCase()
    .replaceAllMapped(RegExp('[à-ÿ]'), (m) => _semAcento[m[0]] ?? m[0]!)
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

final _semAcento = {
  for (final (com, sem) in const [
    ('àáâãäå', 'a'),
    ('èéêë', 'e'),
    ('ìíîï', 'i'),
    ('òóôõö', 'o'),
    ('ùúûü', 'u'),
    ('ç', 'c'),
    ('ñ', 'n'),
  ])
    for (final letra in com.split('')) letra: sem,
};
