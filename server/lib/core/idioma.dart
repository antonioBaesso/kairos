import 'dart:async';

/// Línguas em que o servidor responde. A principal é o inglês.
enum Idioma {
  ingles('English'),
  portugues('Brazilian Portuguese');

  const Idioma(this.paraOModelo);

  /// Como as instruções do modelo a chamam.
  final String paraOModelo;

  /// A primeira língua conhecida de um cabeçalho `Accept-Language`.
  static Idioma ler(String? aceitas) {
    for (final parte in (aceitas ?? '').toLowerCase().split(',')) {
      final lingua = parte.split(';').first.trim().split('-').first;
      if (lingua == 'pt') return portugues;
      if (lingua == 'en') return ingles;
    }
    return ingles;
  }
}

/// A língua do pedido em andamento. Fica na `Zone`, e não numa variável,
/// porque o servidor atende pessoas de línguas diferentes ao mesmo tempo.
Idioma get idiomaAtual => Zone.current[#idioma] as Idioma? ?? Idioma.ingles;

R comIdioma<R>(Idioma idioma, R Function() fazer) =>
    runZoned(fazer, zoneValues: {#idioma: idioma});

/// O texto na língua do pedido.
String tr(String ingles, String portugues) => switch (idiomaAtual) {
  Idioma.ingles => ingles,
  Idioma.portugues => portugues,
};
