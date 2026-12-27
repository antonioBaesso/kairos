import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/presentation/widgets/mapa_base.dart';
import 'package:material_ui/material_ui.dart';

import 'falsos.dart';

/// Abre o app inteiro, sem tocar no aparelho nem na rede.
Future<void> abrirApp(
  WidgetTester tester, {
  bool demo = true,
  LocalizacaoFalsa? localizacao,
  ImagensFalsas? imagens,
}) async {
  await tester.pumpWidget(
    raizDoApp(
      Configuracao.validar(
        demo: demo,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: Configuracao.tileUrlPadrao,
      ),
      aparelho: () => [
        servicoLocalizacaoProvider.overrideWithValue(
          localizacao ?? LocalizacaoFalsa(),
        ),
        imagensDoMapaProvider.overrideWithValue(imagens ?? ImagensFalsas()),
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void usarTela(WidgetTester tester, Size tamanho, {double texto = 1}) {
  tester.view.physicalSize = tamanho;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = texto;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Nenhum erro de layout, nenhum texto cortado nem saindo pela lateral.
void esperarTextoInteiro(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final texto in find.byType(RichText).evaluate()) {
    final paragrafo = texto.renderObject! as RenderParagraph;
    final area = paragrafo.localToGlobal(Offset.zero) & paragrafo.size;
    final largura =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(
      area.left >= 0 && area.right <= largura + 0.01,
      isTrue,
      reason: 'fora da tela: ${paragrafo.text.toPlainText()}',
    );
    expect(
      paragrafo.didExceedMaxLines,
      isFalse,
      reason: 'cortado: ${paragrafo.text.toPlainText()}',
    );
  }
}
