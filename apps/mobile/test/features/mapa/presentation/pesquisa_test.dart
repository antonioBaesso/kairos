import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/cartao_destaque.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

void main() {
  final campo = find.descendant(
    of: find.byType(PainelPesquisa),
    matching: find.byType(TextField),
  );
  final bolhas = find.byType(BolhaLugar);
  Finder naLista(String nome) => find.descendant(
    of: find.byType(PainelPesquisa),
    matching: find.text(nome),
  );

  Future<void> buscar(WidgetTester tester, String texto) async {
    await tester.enterText(campo, texto);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('filtra as bolhas e mostra a lista; limpar restaura tudo', (
    tester,
  ) async {
    await abrirApp(tester);
    final todas = bolhas.evaluate().length;
    expect(todas, greaterThan(2));

    await buscar(tester, 'cinema');
    expect(find.text('1 resultado'), findsOneWidget);
    expect(naLista('Cine Aurora'), findsOneWidget);
    expect(bolhas, findsOneWidget);

    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campo).controller!.text, isEmpty);
    expect(naLista('Cine Aurora'), findsNothing);
    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(bolhas, findsNWidgets(todas));
  });

  testWidgets('tocar no resultado abre o painel', (tester) async {
    await abrirApp(tester);
    await buscar(tester, 'patio');
    await tester.tap(naLista('Bar do Pátio'));
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsOneWidget);
    expect(find.text('Como chegar'), findsOneWidget);
  });

  testWidgets('atalho busca na hora; voltar sai da busca, não do app', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bares'));
    await tester.pumpAndSettle();
    expect(naLista('Bar do Pátio'), findsOneWidget);
    expect(tester.widget<TextField>(campo).focusNode!.hasFocus, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(naLista('Bar do Pátio'), findsNothing);
    expect(tester.widget<TextField>(campo).controller!.text, isEmpty);
  });

  testWidgets('sem resultado, avisa e oferece ver todos', (tester) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester);
    await buscar(tester, 'padaria');
    const aviso = 'Nenhum lugar encontrado com "padaria".';
    expect(
      tester.getSemantics(find.text(aviso)),
      isSemantics(label: aviso, isLiveRegion: true),
    );
    expect(bolhas, findsNothing);
    await tester.tap(find.text('Ver todos os lugares'));
    await tester.pumpAndSettle();
    expect(bolhas, findsWidgets);
    leitor.dispose();
  });

  testWidgets('não fala do texto novo antes de buscar por ele', (tester) async {
    await abrirApp(tester);
    await buscar(tester, 'padaria');
    await tester.enterText(campo, 'bar');
    await tester.pump(const Duration(milliseconds: 299));
    expect(find.textContaining('com "bar"'), findsNothing);
    expect(find.text('Nenhum lugar encontrado com "padaria".'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(naLista('Bar do Pátio'), findsOneWidget);
  });

  testWidgets('sem os lugares, não afirma que não há nenhum', (tester) async {
    final lugares = LugaresFalsos()
      ..resposta = const Erro(FalhaLugares('Sem conexão com a internet.'));
    await abrirApp(tester, lugares: lugares);
    await buscar(tester, 'bar');
    expect(find.textContaining('Nenhum lugar'), findsNothing);
    expect(find.text('Sem conexão com a internet.'), findsOneWidget);

    // Voltou a conexão: a busca que já estava escrita vale
    lugares.resposta = LugaresFalsos(await exemplos()).resposta;
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(naLista('Bar do Pátio'), findsOneWidget);
  });

  testWidgets('a barra sobe com o teclado e o mapa fica no lugar', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    final antes = tester.getRect(campo);
    final voce = tester.getCenter(find.text('Você'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.getRect(campo).bottom, closeTo(antes.bottom - 300, 1));
    expect(tester.getCenter(find.text('Você')), voce);
    await buscar(tester, 'a');
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(PainelPesquisa)).top, greaterThan(0));
  });

  testWidgets('o destaque mostra o que acontece agora e abre o lugar', (
    tester,
  ) async {
    await abrirApp(tester);
    final cartao = find.byType(CartaoDestaque);
    expect(
      find.descendant(of: cartao, matching: find.text('Agora')),
      findsOneWidget,
    );
    await tester.tap(cartao);
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsOneWidget);
  });

  testWidgets('sem programação informada não há destaque', (tester) async {
    await abrirApp(tester, demo: false, lugares: LugaresFalsos());
    expect(tester.getSize(find.byType(CartaoDestaque)).height, 0);
  });

  for (final (tela, texto) in const [
    (Size(320, 568), 2.0),
    (Size(568, 320), 2.0),
    (Size(390, 844), 2.0),
    (Size(844, 390), 1.0),
  ]) {
    testWidgets('$tela a ${texto}x: cabe, com alvos de toque', (tester) async {
      usarTela(tester, tela, texto: texto);
      await abrirApp(tester);
      esperarTextoInteiro(tester);
      // Sem espaço para bolhas, o grupo leva à lista
      expect(
        find.byWidgetPredicate(
          (w) => w is BolhaLugar || w.runtimeType.toString() == '_Grupo',
        ),
        findsWidgets,
      );
      await tester.tap(campo);
      tester.view.viewInsets = FakeViewPadding(bottom: tela.height * 0.45);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(campo.hitTestable(), findsOneWidget);
      await buscar(tester, 'bar');
      expect(tester.takeException(), isNull);
      expect(campo.hitTestable(), findsOneWidget);
      expect(
        tester.getSize(find.byTooltip('Limpar busca')).height,
        greaterThanOrEqualTo(alvoDeToque),
      );
    });
  }
}
