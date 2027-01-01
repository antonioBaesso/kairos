import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/voz.dart';

void main() {
  final microfone = find.byTooltip('Buscar por voz');
  final campo = find.byType(TextField);
  String escrito(WidgetTester t) => t.widget<TextField>(campo).controller!.text;

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('o que foi dito busca como se fosse digitado', (tester) async {
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz);
    await tester.enterText(campo, 'bares');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.widgetWithText(ItemLugar, 'Bar do Pátio'), findsOneWidget);

    await tocar(tester, microfone);
    expect(find.text('Ouvindo…'), findsOneWidget);
    voz.dizer('cinema');
    await tester.pumpAndSettle();
    expect(find.text('cinema'), findsOneWidget);
    await tester.tap(find.text('Parar'));
    await tester.pump();
    voz
      ..dizer('Cinema.')
      ..terminar();
    await tester.pumpAndSettle();
    expect(find.text('Parar'), findsNothing);
    expect(escrito(tester), 'Cinema');
    expect(find.widgetWithText(ItemLugar, 'Cine Aurora'), findsOneWidget);
    expect(find.widgetWithText(ItemLugar, 'Bar do Pátio'), findsNothing);
  });

  testWidgets('tela baixa com o teclado aberto não perde o que foi dito', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz);
    await tester.showKeyboard(campo);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 260 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.tap(microfone);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    voz
      ..dizer('cinema')
      ..terminar();
    await tester.pumpAndSettle();
    expect(escrito(tester), 'cinema');
  });

  testWidgets('cancelar deixa a pesquisa como estava e para de gravar', (
    tester,
  ) async {
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz);
    await tester.enterText(campo, 'bares');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    for (final sair in [find.text('Cancelar'), find.byTooltip('Fechar')]) {
      await tocar(tester, microfone);
      voz.dizer('cinema');
      await tester.pumpAndSettle();
      await tocar(tester, sair);
      expect(voz.gravando, isFalse);
      expect(escrito(tester), 'bares');
      expect(find.widgetWithText(ItemLugar, 'Bar do Pátio'), findsOneWidget);
    }
  });

  testWidgets('explica antes de pedir; negada, oferece os ajustes', (
    tester,
  ) async {
    final voz = VozFalsa(permitida: false)..aceita = false;
    await abrirApp(tester, voz: voz);
    await tocar(tester, microfone);
    expect(find.textContaining('só enquanto você fala'), findsOneWidget);
    expect(find.textContaining('pode enviar o áudio'), findsOneWidget);
    expect(voz.pedidos, 0);
    await tocar(tester, find.text('Continuar'));
    expect(voz.pedidos, 1);
    await tocar(tester, find.text('Abrir ajustes'));
    expect(voz.ajustes, 1);
    await tocar(tester, find.text('Continuar digitando'));

    await tocar(tester, microfone);
    expect(find.text('Abrir ajustes'), findsOneWidget);
    expect(voz.pedidos, 1);
    await tocar(tester, find.text('Continuar digitando'));
    await tester.enterText(campo, 'cinema');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.widgetWithText(ItemLugar, 'Cine Aurora'), findsOneWidget);
  });

  testWidgets('o fim que chega com a folha fechando não muda nada', (
    tester,
  ) async {
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz, movimento: true);
    Future<void> esperar() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final falhou in [false, true]) {
      await tester.tap(microfone);
      await esperar();
      voz.dizer('cinema');
      await tester.pump();
      await tester.tap(find.text('Parar'));
      await tester.pump();
      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      falhou ? voz.falhar(MotivoSemVoz.semRede) : voz.terminar();
      await esperar();
      expect(tester.takeException(), isNull);
      expect(campo, findsOneWidget);
      expect(find.text('Cancelar'), findsNothing);
      expect(escrito(tester), isEmpty);
    }
  });

  testWidgets('falha explica e preserva o que estava digitado', (tester) async {
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz);
    await tester.enterText(campo, 'bares');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tocar(tester, microfone);
    voz.falhar(MotivoSemVoz.semRede);
    await tester.pumpAndSettle();
    expect(find.textContaining('precisa da internet'), findsOneWidget);
    expect(find.text('Abrir ajustes'), findsNothing);
    await tocar(tester, find.text('Tentar de novo'));
    expect(voz.gravando, isTrue);
    await tocar(tester, find.text('Cancelar'));
    expect(escrito(tester), 'bares');
  });

  testWidgets('bloquear o aparelho ou trocar de app fecha e para', (
    tester,
  ) async {
    final voz = VozFalsa();
    await abrirApp(tester, voz: voz);
    await tocar(tester, microfone);
    voz.dizer('cinema');
    await tester.pumpAndSettle();
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(voz.gravando, isFalse);
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('Parar'), findsNothing);
    expect(escrito(tester), isEmpty);
  });

  for (final tela in const [Size(320, 568), Size(568, 320)]) {
    testWidgets('$tela a 200%: campo, explicação, escuta e falha inteiros', (
      tester,
    ) async {
      usarTela(tester, tela, texto: 2);
      final voz = VozFalsa(permitida: false);
      await abrirApp(tester, voz: voz);
      expect(tester.getSize(microfone).shortestSide, greaterThanOrEqualTo(48));
      esperarTextoInteiro(tester);
      await tocar(tester, microfone);
      esperarTextoInteiro(tester);
      await tocar(tester, find.text('Continuar'));
      voz.dizer('bares abertos agora perto de mim');
      await tester.pumpAndSettle();
      esperarTextoInteiro(tester);
      await tester.ensureVisible(find.text('Parar'));
      voz.falhar(MotivoSemVoz.semRede);
      await tester.pumpAndSettle();
      esperarTextoInteiro(tester);
    });
  }
}
