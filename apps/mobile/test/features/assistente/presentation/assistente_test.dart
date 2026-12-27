import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/viagens.dart';

void main() {
  final botao = find.byTooltip('Perguntar ao assistente');
  final campo = find.byType(TextField);

  Future<void> abrir(WidgetTester tester) async {
    await tester.tap(botao);
    await tester.pumpAndSettle();
  }

  Future<void> perguntar(WidgetTester tester, String texto) async {
    await tester.enterText(campo, texto);
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
  }

  testWidgets('na demonstração, sugere pelas regras e abre o lugar', (
    tester,
  ) async {
    await abrirApp(tester);
    await abrir(tester);
    expect(find.text('Demonstração'), findsOneWidget);
    await tester.tap(find.text('O que fazer hoje à noite?'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Modo básico'), findsOneWidget);
    final itens = find.byType(ItemLugar);
    expect(itens, findsNWidgets(3));
    await tester.ensureVisible(itens.first);
    await tester.pumpAndSettle();
    await tester.tap(itens.first);
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsOneWidget);

    // Fechar volta à conversa, que continua lá
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(itens, findsNWidgets(3));
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await abrir(tester);
    expect(itens, findsNWidgets(3));
  });

  testWidgets('digitando, erro e tentar de novo', (tester) async {
    final assistente = AssistenteFalso()
      ..espera = Completer<void>()
      ..resposta = const Erro(FalhaAssistente('Sem conexão com a internet.'));
    await abrirApp(tester, assistente: assistente);
    await abrir(tester);
    await perguntar(tester, 'Onde dançar?');
    expect(find.text('Onde dançar?'), findsOneWidget);
    expect(find.text('Digitando…'), findsOneWidget);
    expect(tester.widget<TextField>(campo).controller!.text, isEmpty);

    // Enquanto responde, dá para escrever, mas não enviar
    await perguntar(tester, 'outra');
    expect(assistente.perguntas, hasLength(1));
    assistente.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Digitando…'), findsNothing);
    expect(find.text('Sem conexão com a internet.'), findsOneWidget);

    assistente.resposta = Ok(
      Resposta(
        texto: 'Que tal um bar?',
        basica: false,
        sugestoes: [Sugestao(enseada, 'Fica na praia.')],
      ),
    );
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Sem conexão com a internet.'), findsNothing);
    expect(find.text('Que tal um bar?'), findsOneWidget);
    expect(find.text('Fica na praia.'), findsOneWidget);
    expect(find.textContaining('inteligência artificial'), findsOneWidget);
    expect(find.textContaining('Modo básico'), findsNothing);
  });

  testWidgets('o leitor de tela ouve o botão, a resposta e o erro', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    final assistente = AssistenteFalso();
    await abrirApp(tester, assistente: assistente);
    expect(
      tester.getSemantics(botao),
      isSemantics(isButton: true, tooltip: 'Perguntar ao assistente'),
    );
    await abrir(tester);
    await perguntar(tester, 'oi');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Certo.')),
      isSemantics(isLiveRegion: true, label: 'Certo.'),
    );
    semantica.dispose();
  });

  for (final (tela, texto) in const [
    (Size(390, 844), 1.0),
    (Size(320, 568), 2.0),
    (Size(844, 390), 1.0),
    (Size(640, 360), 2.0),
  ]) {
    testWidgets('$tela a ${texto}x: botão livre e conversa inteira', (
      tester,
    ) async {
      usarTela(tester, tela, texto: texto);
      await abrirApp(tester);
      expect(botao.hitTestable(), findsOneWidget);
      final canto = tester.getRect(botao);
      for (final b in find.byType(BolhaLugar).evaluate()) {
        final bolha = tester.getRect(find.byWidget(b.widget));
        expect(bolha.overlaps(canto), isFalse, reason: '$bolha $canto');
      }
      await abrir(tester);
      esperarTextoInteiro(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 180);
      await perguntar(tester, 'O que fazer hoje à noite?');
      await tester.pumpAndSettle();
      esperarTextoInteiro(tester);
      expect(campo.hitTestable(), findsOneWidget);
      expect(find.byType(TelaAssistente), findsOneWidget);
    });
  }
}
