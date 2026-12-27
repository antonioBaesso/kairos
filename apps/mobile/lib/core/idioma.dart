/// Línguas do app. A principal é o inglês.
enum Idioma {
  ingles('en'),
  portugues('pt-BR');

  const Idioma(this.codigo);

  /// Como vai no `Accept-Language`: o servidor responde na mesma língua.
  final String codigo;
}

/// Definido pela raiz do app conforme o aparelho, como o
/// `Intl.defaultLocale`: as regras também escrevem textos e não têm
/// `BuildContext`.
Idioma idiomaAtual = Idioma.ingles;

/// O texto, ou o que mais mudar, na língua atual. As duas versões ficam juntas para não se perderem.
T tr<T>(T ingles, T portugues) => switch (idiomaAtual) {
  Idioma.ingles => ingles,
  Idioma.portugues => portugues,
};
