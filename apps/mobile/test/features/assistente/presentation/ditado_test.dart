import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/voz.dart';

void main() {
  final microfone = find.byTooltip('Ditar mensagem');
  final campo = find.byType(TextField);
  String escrito(WidgetTester t) => t.widget<TextField>(campo).controller!.text;

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<AssistenteFalso> abrir(WidgetTester tester, VozFalsa voz) async {
    final assistente = AssistenteFalso();
    await abrirApp(tester, assistente: assistente, voz: voz);
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    return assistente;
  }

  Future<void> ditar(WidgetTester tester, VozFalsa voz, String texto) async {
    await tocar(tester, microfone);
    voz
      ..dizer(texto)
      ..terminar();
    await tester.pumpAndSettle();
  }

  testWidgets('o ditado entra no campo, dá para corrigir e só sai ao enviar', (
    tester,
  ) async {
    final voz = VozFalsa();
    final assistente = await abrir(tester, voz);
    await tester.enterText(campo, 'Hoje');
    await ditar(tester, voz, 'um bar calmo');
    expect(voz.ouviu.single.$2, UsoDaVoz.mensagem);
    expect(escrito(tester), 'Hoje um bar calmo');
    expect(assistente.perguntas, isEmpty);

    await tester.enterText(campo, 'Hoje um bar animado');
    await tocar(tester, find.byTooltip('Enviar'));
    expect(assistente.perguntas.single, 'Hoje um bar animado');
    expect(escrito(tester), isEmpty);
  });

  testWidgets('cancelar ou falhar mantém o rascunho', (tester) async {
    final voz = VozFalsa();
    final assistente = await abrir(tester, voz);
    await tester.enterText(campo, 'Hoje quero ');
    await tocar(tester, microfone);
    voz.dizer('um bar');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Cancelar'));
    expect(voz.gravando, isFalse);
    expect(escrito(tester), 'Hoje quero ');

    await tocar(tester, microfone);
    voz.falhar(MotivoSemVoz.semRede);
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Continuar digitando'));
    expect(escrito(tester), 'Hoje quero ');
    expect(assistente.perguntas, isEmpty);
  });

  testWidgets('tocar de novo com a folha fechando não revive a captura', (
    tester,
  ) async {
    final voz = VozFalsa();
    await abrirApp(
      tester,
      assistente: AssistenteFalso(),
      voz: voz,
      movimento: true,
    );
    Future<void> esperar() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.byTooltip('Perguntar ao assistente'));
    await esperar();
    await tester.tap(microfone);
    await esperar();
    voz.dizer('um bar');
    await tester.pump();
    await tester.tap(find.text('Cancelar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(microfone, warnIfMissed: false);
    await esperar();
    expect(voz.gravando, isFalse);
    expect(find.text('Cancelar'), findsNothing);

    await tester.tap(microfone);
    await esperar();
    expect(voz.ouviu, hasLength(2));
    expect(find.text('Pode falar.'), findsOneWidget);
  });

  testWidgets('deitado a 200%, com o teclado e um rascunho longo, cabe', (
    tester,
  ) async {
    for (final (tela, teclado) in const [
      (Size(568, 320), 200),
      (Size(640, 360), 220),
    ]) {
      usarTela(tester, tela, texto: 2);
      await abrir(tester, VozFalsa());
      await tester.showKeyboard(campo);
      tester.view.viewInsets = FakeViewPadding(
        bottom: teclado * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.enterText(campo, 'Hoje quero um bar calmo com música');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      tester.view.resetViewInsets();
    }
  });

  testWidgets('se o envio falha, a mensagem ditada fica e pode ser repetida', (
    tester,
  ) async {
    final voz = VozFalsa();
    final assistente = await abrir(tester, voz)
      ..resposta = const Erro(FalhaAssistente('Sem conexão com a internet.'));
    await ditar(tester, voz, 'Onde dançar?');
    await tocar(tester, find.byTooltip('Enviar'));
    expect(find.text('Onde dançar?'), findsOneWidget);
    await tocar(tester, find.text('Tentar de novo'));
    expect(assistente.perguntas, ['Onde dançar?', 'Onde dançar?']);
  });

  testWidgets('sem permissão ou sem serviço, o chat por texto continua', (
    tester,
  ) async {
    final voz = VozFalsa(permitida: false)..aceita = false;
    final assistente = await abrir(tester, voz);
    await tocar(tester, microfone);
    expect(find.textContaining('só enquanto você fala'), findsOneWidget);
    await tocar(tester, find.text('Continuar'));
    expect(find.text('Abrir ajustes'), findsOneWidget);
    await tocar(tester, find.text('Continuar digitando'));

    voz
      ..permitida = true
      ..problema = MotivoSemVoz.indisponivel;
    await tocar(tester, microfone);
    expect(find.textContaining('não tem reconhecimento'), findsOneWidget);
    await tocar(tester, find.text('Continuar digitando'));
    await tester.enterText(campo, 'oi');
    await tocar(tester, find.byTooltip('Enviar'));
    expect(assistente.perguntas.single, 'oi');
  });

  testWidgets('o ditado respeita o limite da mensagem', (tester) async {
    final voz = VozFalsa();
    await abrir(tester, voz);
    await ditar(tester, voz, List.filled(200, 'bar').join(' '));
    expect(escrito(tester).length, lessThanOrEqualTo(500));
    expect(escrito(tester), endsWith(' bar'));
    final aviso = find.text('Não coube tudo.');
    expect(aviso, findsOneWidget);
    await tester.enterText(campo, 'bar');
    await tester.pump();
    expect(aviso, findsNothing);

    // Sem espaço para nenhuma palavra, o rascunho fica e o aviso explica
    await tester.enterText(campo, 'a' * 499);
    await ditar(tester, voz, 'bar');
    expect(escrito(tester), 'a' * 499);
    expect(aviso, findsOneWidget);
  });

  testWidgets('o leitor de tela encontra o microfone e lê o ditado', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    final voz = VozFalsa();
    await abrir(tester, voz);
    expect(
      tester.getSemantics(microfone),
      isSemantics(isButton: true, tooltip: 'Ditar mensagem'),
    );
    await ditar(tester, voz, 'um bar calmo');
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(isTextField: true, value: 'um bar calmo'),
    );
    semantica.dispose();
  });

  for (final tela in const [Size(320, 568), Size(568, 320)]) {
    testWidgets('$tela a 200%, com o teclado: campo e botões cabem', (
      tester,
    ) async {
      usarTela(tester, tela, texto: 2);
      final voz = VozFalsa();
      await abrir(tester, voz);
      await tester.showKeyboard(campo);
      tester.view.viewInsets = FakeViewPadding(
        bottom: 160 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      esperarTextoInteiro(tester);
      for (final b in [microfone, find.byTooltip('Enviar')]) {
        expect(tester.getSize(b).shortestSide, greaterThanOrEqualTo(48));
      }
      await tester.tap(microfone);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      voz
        ..dizer('um bar calmo')
        ..terminar();
      await tester.pumpAndSettle();
      expect(escrito(tester), 'um bar calmo');
      await ditar(tester, voz, List.filled(200, 'bar').join(' '));
      expect(tester.takeException(), isNull);
      expect(find.text('Não coube tudo.').hitTestable(), findsOneWidget);
    });
  }
}
