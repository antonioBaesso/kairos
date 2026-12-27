import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/app/rotas.dart';
import 'package:kairos/core/result.dart';
import 'package:material_ui/material_ui.dart';

import '../apoio/abrir_app.dart';

void main() {
  testWidgets('abre na tela inicial, sem o contador do modelo', (tester) async {
    await abrirApp(tester);

    expect(find.text('Kairos'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);
  });

  testWidgets('mostra o selo só na demonstração', (tester) async {
    await abrirApp(tester);
    expect(find.text('Demonstração'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester, demo: false);
    expect(find.text('Kairos'), findsOneWidget);
    expect(find.text('Demonstração'), findsNothing);
  });

  testWidgets('segue o tema do aparelho', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    for (final brilho in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brilho;
      await abrirApp(tester);
      await tester.pumpAndSettle();
      final contexto = tester.element(find.text('Kairos'));
      expect(Theme.of(contexto).brightness, brilho);
    }
  });

  testWidgets('rota desconhecida oferece a volta ao início', (tester) async {
    await abrirApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.text('Kairos')),
    );
    container.read(rotasProvider).go('/nao-existe');
    await tester.pumpAndSettle();
    expect(find.text('Página não encontrada'), findsOneWidget);

    await tester.tap(find.text('Voltar ao início'));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('configuração inválida é explicada na tela', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('pt', 'BR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      raizDoApp(const Erro(FalhaConfiguracao('Informe API_URL.'))),
    );

    expect(find.text('Configuração inválida'), findsOneWidget);
    expect(find.text('Informe API_URL.'), findsOneWidget);
  });
}
