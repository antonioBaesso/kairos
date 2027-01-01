import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_com_rotulo.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/cartao_destaque.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/widgets/cabecalho_mapa.dart';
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

  testWidgets('com o teclado aberto, voltar só fecha o teclado', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.enterText(find.byType(TextField), 'bar');
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.binding.handlePopRoute();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    final campo = tester.widget<TextField>(find.byType(TextField));
    expect(campo.focusNode!.hasFocus, isFalse);
    expect(campo.controller!.text, 'bar');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(campo.controller!.text, isEmpty);
  });

  testWidgets('atalho busca na hora; voltar sai da busca, não do app', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bares'));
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
    // Sem teclado, o aparelho reserva a borda de baixo para os gestos
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    final antes = tester.getRect(campo);
    final voce = tester.getCenter(find.text('Você'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.view.padding = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.getRect(campo).bottom, closeTo(antes.bottom - 300 + 34, 1));
    expect(tester.getCenter(find.text('Você')), voce);
    await buscar(tester, 'bar');
    expect(naLista('Bar do Pátio'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(PainelPesquisa)).top, greaterThan(0));
  });

  testWidgets('tocar no mapa fecha o teclado; abrir um lugar também', (
    tester,
  ) async {
    await abrirApp(tester);
    bool focado() => tester.widget<TextField>(campo).focusNode!.hasFocus;
    await tester.tap(campo);
    await tester.pumpAndSettle();
    expect(focado(), isTrue);
    await tester.tapAt(tester.getCenter(find.text('Você')));
    await tester.pumpAndSettle();
    expect(focado(), isFalse);

    await buscar(tester, 'patio');
    expect(focado(), isTrue);
    await tester.tap(naLista('Bar do Pátio'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsNothing);
    expect(focado(), isFalse);
    expect(naLista('Bar do Pátio'), findsOneWidget);
  });

  testWidgets('o atalho escolhido fica marcado e dá para trocar por outro', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bares'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bares'));
    await tester.pumpAndSettle();
    final bares = find.widgetWithText(TextButton, 'Bares');
    final cinema = find.widgetWithText(TextButton, 'Cinema');
    expect(tester.getSemantics(bares), isSemantics(isSelected: true));
    expect(tester.getSemantics(cinema), isSemantics(isSelected: false));

    await tester.ensureVisible(cinema);
    await tester.pumpAndSettle();
    await tester.tap(cinema);
    await tester.pumpAndSettle();
    expect(naLista('Cine Aurora'), findsOneWidget);
    expect(naLista('Bar do Pátio'), findsNothing);
    expect(tester.getSemantics(cinema), isSemantics(isSelected: true));

    await tester.tap(cinema);
    await tester.pumpAndSettle();
    expect(naLista('Cine Aurora'), findsNothing);
    leitor.dispose();
  });

  testWidgets('o leitor de tela sabe o que é o campo, vazio ou escrito', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester);
    final rotulado = isSemantics(label: 'Buscar lugares', isTextField: true);
    expect(tester.getSemantics(campo), rotulado);
    await buscar(tester, 'bar');
    expect(tester.getSemantics(campo), rotulado);
    leitor.dispose();
  });

  testWidgets('com o teclado aberto, o aviso continua à vista', (tester) async {
    final lugares = LugaresFalsos()
      ..resposta = const Erro(FalhaLugares('Sem conexão com a internet.'));
    for (final tela in const [Size(390, 844), Size(844, 390)]) {
      usarTela(tester, tela);
      await abrirApp(tester, lugares: lugares);
      const teclado = 200.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: teclado);
      await buscar(tester, 'bar');
      final aviso = find.text('Sem conexão com a internet.');
      expect(aviso.hitTestable(), findsOneWidget, reason: '$tela');
      expect(
        tester.getRect(aviso).bottom,
        lessThan(tela.height - teclado),
        reason: '$tela',
      );
    }
  });

  testWidgets('deitada com teclado, cabe um resultado abaixo do cabeçalho', (
    tester,
  ) async {
    usarTela(tester, const Size(844, 390));
    await abrirApp(tester);
    await tester.tap(campo);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campo).focusNode!.hasFocus, isTrue);
    await buscar(tester, 'patio');
    final painel = tester.getRect(find.byType(PainelPesquisa));
    final cabecalho = tester.getRect(find.byType(CabecalhoMapa));
    expect(painel.top, greaterThanOrEqualTo(cabecalho.bottom));
    final item = tester.getRect(
      find.descendant(
        of: find.byType(PainelPesquisa),
        matching: find.byType(ItemLugar),
      ),
    );
    expect(item.top, greaterThanOrEqualTo(painel.top));
    expect(item.bottom, lessThanOrEqualTo(painel.bottom + Espacos.xs));
  });

  testWidgets('deitada, a pesquisa desvia do recorte da câmera', (
    tester,
  ) async {
    usarTela(tester, const Size(844, 390));
    tester.view.padding = const FakeViewPadding(left: 47, right: 47);
    tester.view.viewPadding = const FakeViewPadding(left: 47, right: 47);
    await abrirApp(tester);
    expect(tester.getRect(campo).left, 47 + Espacos.md);
    await buscar(tester, 'cinema');
    expect(tester.getRect(find.byType(ItemLugar)).left, 47 + Espacos.md);
    // A pessoa fica no meio do que a pesquisa não cobre
    final painel = tester.getRect(find.byType(PainelPesquisa));
    expect(
      tester.getCenter(find.text('Você')).dx,
      closeTo((painel.right + 844) / 2, 1),
    );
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

  for (final (tela, borda, texto) in const [
    (Size(568, 320), 34.0, 1.5),
    (Size(568, 320), 34.0, 2.0),
    (Size(640, 360), 48.0, 2.0),
  ]) {
    testWidgets('$tela a ${texto}x com borda $borda: cabe sem teclado', (
      tester,
    ) async {
      usarTela(tester, tela, texto: texto);
      tester.view.viewPadding = FakeViewPadding(bottom: borda);
      tester.view.padding = FakeViewPadding(bottom: borda);
      await abrirApp(tester);
      await tester.tap(campo);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(campo.hitTestable(), findsOneWidget);
    });
  }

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
        find.byWidgetPredicate((w) => w is BolhaLugar || w is BolhaDoGrupo),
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

  for (final texto in const [1.0, 2.0]) {
    testWidgets('deitado a ${texto}x com o teclado, o resultado aparece', (
      tester,
    ) async {
      usarTela(tester, const Size(915, 411), texto: texto);
      await abrirApp(tester);
      await tester.tap(campo);
      tester.view.viewInsets = const FakeViewPadding(bottom: 262);
      await tester.enterText(campo, 'casa');
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final nome = tester.getRect(naLista('Casa Manjericão'));
      expect(nome.top, greaterThan(0));
      expect(nome.bottom, lessThan(411 - 262));
      await tester.tap(naLista('Casa Manjericão'));
      await tester.pumpAndSettle();
      expect(find.byType(PainelLugar), findsOneWidget);
    });
  }
}
