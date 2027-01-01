import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/presentation/calendario.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiros.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/roteiros.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  /// A lista só constrói o que está perto da tela.
  Future<void> rolarAte(WidgetTester tester, Finder alvo) async {
    await tester.scrollUntilVisible(
      alvo,
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    esperarTextoInteiro(tester);
  }

  Finder dia(String n) =>
      find.descendant(of: find.byType(Calendario), matching: find.text(n));
  final reagendar = find.widgetWithText(FilledButton, 'Reagendar');

  Future<void> abrirRoteiros(WidgetTester tester) async {
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tocar(tester, find.text('Meus roteiros'));
    expect(find.byType(TelaRoteiros), findsOneWidget);
  }

  final bar = lugarAberto('bar', Categoria.bar);
  final naTerca = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);

  for (final (tela, texto) in const [
    (Size(320, 568), 1.0),
    (Size(320, 568), 2.0),
    (Size(568, 320), 2.0),
  ]) {
    testWidgets('$tela a ${texto}x: calendário, roteiro e escolha inteiros', (
      tester,
    ) async {
      usarTela(tester, tela, texto: texto);
      await abrirApp(
        tester,
        roteiros: RoteirosFalsos([
          marcado('1', naTerca.inicio, [
            bar,
            lugarAberto('cine', Categoria.cinema, passo: 1),
          ], retiradas: 1),
        ]),
      );
      await abrirRoteiros(tester);
      esperarTextoInteiro(tester);
      await rolarAte(tester, find.text('Bar e cinema'));
      await tocar(tester, find.text('Bar e cinema'));
      esperarTextoInteiro(tester);
      await rolarAte(tester, find.text('Lugar cine'));
      await rolarAte(tester, reagendar);
      await tocar(tester, reagendar);
      esperarTextoInteiro(tester);
      for (final linha in ['Dia', 'Hora de começar']) {
        await rolarAte(tester, find.text(linha));
        await tocar(tester, find.text(linha));
        expect(tester.takeException(), isNull);
        await tocar(tester, find.text('OK'));
      }
    });
  }

  for (final tema in Brightness.values) {
    testWidgets('dá para ler e tocar no tema ${tema.name}', (tester) async {
      final leitor = tester.ensureSemantics();
      tester.platformDispatcher.platformBrightnessTestValue = tema;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await abrirApp(tester, roteiros: RoteirosFalsos([naTerca]));
      await abrirRoteiros(tester);
      await tocar(tester, dia('29'));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      final alvo = find.ancestor(of: dia('29'), matching: find.byType(Ink));
      expect(tester.getSize(alvo).height, greaterThanOrEqualTo(alvoDeToque));
      await tocar(tester, find.text('Bar'));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      leitor.dispose();
    });
  }
}
