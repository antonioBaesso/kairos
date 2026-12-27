import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/voltar_para_onde_estou.dart';
import 'package:kairos/features/mapa/presentation/tela_explorar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('explorar: escolher a cidade leva o mapa e as bolhas para lá', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    expect(find.byType(TelaExplorar), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'rio de jan');
    await tester.pump();
    await tocar(tester, find.text('Rio de Janeiro').last);
    esperarNoMeio(tester, rio.centro);
    expect(find.text('Rio de Janeiro, RJ'), findsOneWidget);
    expect(find.text('Bar da Enseada'), findsWidgets);
    expect(find.text('Bar do Pátio'), findsNothing);

    await tocar(tester, find.text('Voltar para onde estou'));
    esperarNoMeio(tester, ondeEstou);
    expect(find.text('Perto de você'), findsOneWidget);
    expect(find.text('Voltar para onde estou'), findsNothing);
  });

  for (final (tela, borda, texto) in const [
    (Size(390, 844), 34.0, 1.0),
    (Size(390, 844), 34.0, 2.0),
    (Size(320, 568), 0.0, 2.0),
    (Size(568, 320), 34.0, 1.5),
    (Size(568, 320), 34.0, 2.0),
    (Size(640, 360), 48.0, 2.0),
  ]) {
    testWidgets('$tela a ${texto}x: o botão de voltar cabe, até buscando', (
      tester,
    ) async {
      usarTela(tester, tela, texto: texto);
      tester.view.viewPadding = FakeViewPadding(bottom: borda);
      tester.view.padding = FakeViewPadding(bottom: borda);
      await abrirApp(tester);
      ProviderScope.containerOf(tester.element(find.byType(TextField)))
          .read(localAtualProvider.notifier)
          .escolherCidade(rio);
      await tester.pumpAndSettle();
      final voltar = find.byType(VoltarParaOndeEstou);
      expect(tester.takeException(), isNull);
      expect(voltar.hitTestable(), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'bar');
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(voltar.hitTestable(), findsOneWidget);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      await tocar(tester, voltar);
      expect(voltar, findsNothing);
    });
  }

  for (final (tela, teclado, texto) in const [
    (Size(844, 390), 200.0, 1.0),
    (Size(844, 390), 200.0, 2.0),
    (Size(320, 568), 260.0, 2.0),
  ]) {
    testWidgets('$tela a ${texto}x: com o teclado, o resultado aparece', (
      tester,
    ) async {
      usarTela(tester, tela, texto: texto);
      await abrirApp(tester);
      await tocar(tester, find.byTooltip('Explorar outro lugar'));
      final campo = find.byType(TextField);
      await tocar(tester, campo);
      tester.view.viewInsets = FakeViewPadding(bottom: teclado);
      await tester.pumpAndSettle();
      await tester.enterText(campo, 'rio');
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      expect(find.text('Rio de Janeiro').hitTestable(), findsOneWidget);
      await tester.enterText(campo, 'xyz');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Nenhuma cidade encontrada').hitTestable(),
        findsOneWidget,
      );
    });
  }

  testWidgets('tela pequena com teclado, em outra cidade: o campo cabe', (
    tester,
  ) async {
    for (final (topo, teclado) in const [(24.0, 260.0), (0.0, 260.0)]) {
      usarTela(tester, const Size(320, 568));
      tester.view.padding = FakeViewPadding(top: topo);
      tester.view.viewPadding = FakeViewPadding(top: topo);
      await abrirApp(tester);
      final campo = find.byType(TextField);
      ProviderScope.containerOf(tester.element(campo))
          .read(localAtualProvider.notifier)
          .escolherCidade(rio);
      await tester.pumpAndSettle();
      await tester.tap(campo);
      tester.view.viewInsets = FakeViewPadding(bottom: teclado);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(campo).bottom, lessThanOrEqualTo(568 - teclado));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpWidget(const SizedBox());
    }
  });
}
