import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';

/// Carrega a fonte do app. A padrão dos testes é bem mais larga, e as medidas
/// não valeriam para a tela real.
///
/// Os testes leem os textos em português; os de inglês ficam em
/// `app/ingles_test.dart`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonte = FontLoader('Inter');
  for (final peso in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    fonte.addFont(rootBundle.load('assets/fontes/Inter-$peso.ttf'));
  }
  await fonte.load();
  idiomaAtual = Idioma.portugues;
  await testMain();
}
