import 'package:flutter/widgets.dart';
import 'package:kairos/core/idioma.dart';

const _ingles = Locale('en');
const _portugues = Locale('pt', 'BR');

/// O inglês vem primeiro: vale quando o aparelho não está em nenhuma delas.
const linguasDoApp = [_ingles, _portugues];

/// Passa os textos do app para a língua do aparelho e devolve qual é.
Locale adotarIdiomaDoAparelho() {
  final lingua = basicLocaleListResolution(
    WidgetsBinding.instance.platformDispatcher.locales,
    linguasDoApp,
  );
  idiomaAtual = lingua == _portugues ? Idioma.portugues : Idioma.ingles;
  return lingua;
}

/// Refaz [raiz] e tudo dentro dela, até o que é `const`: os textos não vêm de
/// um `InheritedWidget`, então ninguém avisaria quem já está na tela.
void refazerTextos(Element raiz) {
  raiz
    ..markNeedsBuild()
    ..visitChildren(refazerTextos);
}
