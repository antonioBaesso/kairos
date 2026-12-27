import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/presentation/escolhas_roteiro.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder opcao(String nome) => find.widgetWithText(ChoiceChip, nome);
  final montar = find.widgetWithText(FilledButton, 'Montar roteiro');

  Future<void> abrirEscolhas(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Perguntar ao assistente'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Montar roteiro'));
  }

  testWidgets('escolhe, monta sem o assistente e abre uma parada', (
    tester,
  ) async {
    final assistente = AssistenteFalso();
    await abrirApp(tester, assistente: assistente);
    await abrirEscolhas(tester);
    await tocar(tester, opcao('6 horas'));
    await tocar(tester, opcao('Bar'));
    await tocar(tester, opcao('Balada'));
    await tocar(tester, opcao('Balada'));
    await tocar(tester, opcao('Tranquilo'));
    await tocar(tester, montar);

    expect(find.byType(EscolhasRoteiro), findsNothing);
    expect(
      find.text('Roteiro de 6 horas, ritmo tranquilo, até 2 km, com bar'),
      findsOneWidget,
    );
    expect(find.textContaining('Roteiro com'), findsOneWidget);
    expect(find.text('Demonstração'), findsOneWidget);
    expect(find.textContaining('sem inteligência artificial'), findsOneWidget);
    expect(assistente.perguntas, isEmpty);

    await tocar(tester, find.byType(ItemLugar).first);
    expect(find.byType(PainelLugar), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    // As escolhas continuam lá para o próximo
    await tester.tap(find.byTooltip('Montar roteiro'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(opcao('6 horas')).selected, isTrue);
    expect(tester.widget<ChoiceChip>(opcao('Balada')).selected, isFalse);
  });

  testWidgets('sem nada que sirva, diz o que tentar', (tester) async {
    await abrirApp(tester, lugares: LugaresFalsos([]), demo: false);
    await abrirEscolhas(tester);
    await tocar(tester, montar);
    expect(find.textContaining('Nada por aqui coube'), findsOneWidget);
    expect(find.byType(ItemLugar), findsNothing);
  });

  testWidgets('escolhas e roteiro inteiros em tela pequena com texto a 200%', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(tester);
    await abrirEscolhas(tester);
    esperarTextoInteiro(tester);
    for (final chip in find.byType(ChoiceChip).evaluate()) {
      expect(chip.size!.height, greaterThanOrEqualTo(48));
    }
    await tocar(tester, montar);
    expect(find.textContaining('Roteiro com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o leitor de tela sabe o que está escolhido', (tester) async {
    final semantica = tester.ensureSemantics();
    await abrirApp(tester);
    await abrirEscolhas(tester);
    SemanticsData dados(String nome) =>
        tester.getSemantics(opcao(nome)).getSemanticsData();
    expect(dados('4 horas').flagsCollection.isSelected, Tristate.isTrue);
    expect(dados('2 horas').flagsCollection.isSelected, Tristate.isFalse);
    semantica.dispose();
  });
}
