import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/app/rotas.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _abrir(WidgetTester tester, {bool demo = true}) =>
    tester.pumpWidget(
      raizDoApp(
        Configuracao.validar(
          demo: demo,
          apiUrl: 'https://api.exemplo.com',
          tileUrl: Configuracao.tileUrlPadrao,
        ),
      ),
    );

void main() {
  testWidgets('abre na tela inicial, sem o contador do modelo', (tester) async {
    await _abrir(tester);

    expect(find.text('Kairos'), findsOneWidget);
    expect(find.text('Seu mapa vai aparecer aqui'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('mostra o selo só na demonstração', (tester) async {
    await _abrir(tester);
    expect(find.text('Demonstração'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _abrir(tester, demo: false);
    expect(find.text('Kairos'), findsOneWidget);
    expect(find.text('Demonstração'), findsNothing);
  });

  testWidgets('segue o tema do aparelho', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final brilho in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brilho;
      await _abrir(tester);
      await tester.pumpAndSettle();
      final contexto = tester.element(find.text('Kairos'));
      expect(Theme.of(contexto).brightness, brilho);
    }
  });

  testWidgets('rota desconhecida oferece a volta ao início', (tester) async {
    await _abrir(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.text('Kairos')),
    );
    container.read(rotasProvider).go('/nao-existe');
    await tester.pumpAndSettle();
    expect(find.text('Página não encontrada'), findsOneWidget);

    await tester.tap(find.text('Voltar ao início'));
    await tester.pumpAndSettle();
    expect(find.text('Seu mapa vai aparecer aqui'), findsOneWidget);
  });

  testWidgets('configuração inválida é explicada na tela', (tester) async {
    await tester.pumpWidget(
      raizDoApp(const Erro(FalhaConfiguracao('Informe API_URL.'))),
    );

    expect(find.text('Configuração inválida'), findsOneWidget);
    expect(find.text('Informe API_URL.'), findsOneWidget);
  });

  testWidgets('cabe em tela pequena com texto a 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _abrir(tester);

    expect(tester.takeException(), isNull);
    for (final texto in find.byType(RichText).evaluate()) {
      final paragrafo = texto.renderObject! as RenderParagraph;
      expect(
        paragrafo.didExceedMaxLines,
        isFalse,
        reason: 'cortado: ${paragrafo.text.toPlainText()}',
      );
    }
    expect(find.text('Demonstração'), findsOneWidget);
  });
}
