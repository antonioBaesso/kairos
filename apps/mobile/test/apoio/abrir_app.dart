import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/mapa/application/como_chegar.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/mapa/presentation/widgets/mapa_base.dart';
import 'package:material_ui/material_ui.dart';

import 'falsos.dart';

/// Abre o app inteiro, sem tocar no aparelho nem na rede.
Future<void> abrirApp(
  WidgetTester tester, {
  bool demo = true,
  LocalizacaoFalsa? localizacao,
  ImagensFalsas? imagens,
  LugaresFalsos? lugares,
  DateTime? agora,
  Relogio? relogioDoTeste,
  ImageProvider Function(Uri)? fotos,
  AppDeMapasFalso? mapas,
  bool movimento = false,
}) async {
  // As bolhas balançam sem parar; parado é o padrão para os testes terminarem
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: !movimento);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final relogio = relogioDoTeste ?? RelogioParado(agora ?? noiteDeDomingo);
  await tester.pumpWidget(
    raizDoApp(
      Configuracao.validar(
        demo: demo,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: Configuracao.tileUrlPadrao,
      ),
      aparelho: (_) => [
        servicoLocalizacaoProvider.overrideWithValue(
          localizacao ?? LocalizacaoFalsa(),
        ),
        relogioProvider.overrideWithValue(relogio),
        aleatorioProvider.overrideWithValue(const AcasoFixo(1)),
        repositorioLugaresProvider.overrideWithValue(
          lugares ?? (demo ? LugaresDemonstracao(relogio) : LugaresFalsos()),
        ),
        appDeMapasProvider.overrideWithValue(mapas ?? AppDeMapasFalso()),
        fotosProvider.overrideWithValue(fotos ?? abrirFoto),
        imagensDoMapaProvider.overrideWithValue(imagens ?? ImagensFalsas()),
      ],
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  // O recado de carregando sai, e o mapa ganha o espaço dele
  await tester.pump();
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
