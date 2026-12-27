import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/viagens.dart';

const mirante = PontoInteresse(
  id: 'mirante',
  nome: 'Mirante do Arpoador',
  categoria: Categoria.turismo,
  local: Coordenada(-22.9889, -43.1925),
);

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
    expect(find.text('Demonstração').hitTestable(), findsOneWidget);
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

    // Cada motivo é lido logo antes do lugar dele
    assistente.resposta = Ok(
      Resposta(
        texto: 'Duas ideias:',
        basica: false,
        sugestoes: [
          Sugestao(enseada, 'Fica na praia.'),
          Sugestao(mirante, 'Tem pôr do sol.'),
        ],
      ),
    );
    await perguntar(tester, 'mais');
    await tester.pumpAndSettle();
    final lidos = [
      for (final n in tester.semantics.simulatedAccessibilityTraversal())
        n.label,
    ];
    final ordem = [
      'Duas ideias:',
      'Fica na praia.',
      enseada.nome,
      'Tem pôr do sol.',
      mirante.nome,
      'Feito por',
    ].map((t) => lidos.lastIndexWhere((l) => l.startsWith(t))).toList();
    expect(ordem, isNot(contains(-1)));
    expect(ordem, orderedEquals([...ordem]..sort()));

    assistente.resposta = const Erro(FalhaAssistente('Sem conexão.'));
    await perguntar(tester, 'e agora?');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Sem conexão.')),
      isSemantics(isLiveRegion: true, label: 'Sem conexão.'),
    );
    semantica.dispose();
  });

  testWidgets('abrir o teclado não esconde o "Tentar de novo"', (tester) async {
    usarTela(tester, const Size(844, 390), texto: 2);
    final assistente = AssistenteFalso()
      ..resposta = const Erro(FalhaAssistente('Sem conexão com a internet.'));
    await abrirApp(tester, assistente: assistente);
    await abrir(tester);
    await perguntar(tester, 'Onde dançar?');
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(find.text('Tentar de novo').hitTestable(), findsOneWidget);
  });

  testWidgets('girar o aparelho mantém a última fala à vista', (tester) async {
    usarTela(tester, const Size(390, 844), texto: 1.5);
    await abrirApp(tester, assistente: AssistenteFalso());
    await abrir(tester);
    for (final pergunta in const ['um', 'dois', 'três', 'quatro']) {
      await perguntar(tester, pergunta);
      await tester.pumpAndSettle();
    }
    expect(find.text('Certo.').last.hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(find.text('Certo.').last.hitTestable(), findsOneWidget);
  });

  testWidgets('tocar fora ou arrastar fecha o teclado; enviar não', (
    tester,
  ) async {
    await abrirApp(tester, assistente: AssistenteFalso());
    await abrir(tester);
    bool digitando() => tester
        .state<EditableTextState>(find.byType(EditableText))
        .widget
        .focusNode
        .hasFocus;
    await perguntar(tester, 'oi');
    await tester.pumpAndSettle();
    expect(digitando(), isTrue);
    await tester.tap(find.text('Certo.'));
    await tester.pumpAndSettle();
    expect(digitando(), isFalse);
    await tester.tap(campo);
    await tester.pump();
    expect(digitando(), isTrue);
    await tester.drag(find.text('Certo.'), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(digitando(), isFalse);
  });

  testWidgets('a pergunta não passa do limite do servidor, nem com emojis', (
    tester,
  ) async {
    final assistente = AssistenteFalso();
    await abrirApp(tester, assistente: assistente);
    await abrir(tester);
    await tester.enterText(campo, 'a' * 600);
    expect(tester.widget<TextField>(campo).controller!.text, 'a' * 500);
    await tester.enterText(campo, '🎉' * 250);
    await tester.enterText(campo, '🎉' * 251);
    expect(tester.widget<TextField>(campo).controller!.text, '🎉' * 250);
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
      // A resposta abre pelo começo, com o selo junto
      expect(find.text('Demonstração').hitTestable(), findsOneWidget);
      expect(find.byType(TelaAssistente), findsOneWidget);
    });
  }
}
