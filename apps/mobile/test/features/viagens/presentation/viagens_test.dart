import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/tela_explorar.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

/// Mais do que cabe na tela.
final _muitos = [
  for (var i = 0; i < 12; i++)
    (
      ponto: PontoInteresse(
        id: '$i',
        nome: 'Bar $i',
        categoria: Categoria.bar,
        local: enseada.local,
      ),
      ficticio: true,
    ),
];

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  final explorar = find.byTooltip('Explorar outro lugar');
  Future<void> abrirViagens(WidgetTester tester) async {
    await tocar(tester, explorar);
    await tocar(tester, find.text('Minhas viagens'));
  }

  Future<void> escolherDia(WidgetTester tester, String campo, int dia) async {
    await tocar(tester, find.text(campo));
    await tester.tap(find.text('$dia').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  testWidgets('cria uma viagem; volta antes da ida é recusada com mensagem', (
    tester,
  ) async {
    final aparelho = ViagensFalsas();
    await abrirApp(tester, viagens: aparelho);
    await abrirViagens(tester);
    expect(find.text('Nenhuma viagem ainda'), findsOneWidget);
    await tocar(tester, find.text('Nova viagem'));

    await tocar(tester, find.text('Salvar viagem'));
    expect(find.text('Dê um nome à viagem.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Verão no Rio');
    await tocar(tester, find.text('Destino'));
    await tocar(tester, find.text('Rio de Janeiro'));
    await escolherDia(tester, 'Ida', 20);
    await escolherDia(tester, 'Volta', 10);
    await tocar(tester, find.text('Salvar viagem'));
    expect(
      find.text('A volta não pode ser antes da ida. Confira as datas.'),
      findsOneWidget,
    );
    expect(aparelho.guardadas, isEmpty);

    await escolherDia(tester, 'Volta', 22);
    await tocar(tester, find.text('Salvar viagem'));
    expect(find.text('Minhas viagens'), findsOneWidget);
    expect(find.text('Verão no Rio'), findsOneWidget);
    final v = aparelho.guardadas.single;
    expect(v.destino, rio);
    expect(v.inicio, (ano: 2026, mes: 12, dia: 20));
    expect(v.fim, (ano: 2026, mes: 12, dia: 22));
  });

  testWidgets('edita sem perder os lugares e apaga só com confirmação', (
    tester,
  ) async {
    final aparelho = ViagensFalsas([
      criarViagem('v', nome: 'Férias', lugares: [enseadaGuardada]),
    ]);
    await abrirApp(tester, viagens: aparelho);
    await abrirViagens(tester);
    await tocar(tester, find.text('Férias'));
    await tocar(tester, find.byTooltip('Editar viagem'));
    await tester.enterText(find.byType(TextField), 'Férias de janeiro');
    await tocar(tester, find.text('Salvar viagem'));
    expect(find.text('Férias de janeiro'), findsOneWidget);
    expect(aparelho.guardadas.single.lugares, hasLength(1));

    await tocar(tester, find.text('Apagar viagem'));
    await tocar(tester, find.text('Cancelar'));
    expect(aparelho.guardadas, hasLength(1));
    await tocar(tester, find.text('Apagar viagem'));
    await tocar(tester, find.text('Apagar'));
    expect(aparelho.guardadas, isEmpty);
    expect(find.text('Nenhuma viagem ainda'), findsOneWidget);
  });

  testWidgets('guarda um lugar pelo painel, e a viagem leva de volta a ele', (
    tester,
  ) async {
    final aparelho = ViagensFalsas([criarViagem('v', nome: 'Férias')]);
    await abrirApp(tester, viagens: aparelho);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar em viagem'));
    await tocar(tester, find.text('Férias'));
    expect(aparelho.guardadas.single.lugares.single.ponto.nome, 'Bar do Pátio');
    await tester.tap(find.byTooltip('Fechar').last);
    await tester.pumpAndSettle();
    expect(find.text('Guardado em viagem'), findsOneWidget);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await abrirViagens(tester);
    await tocar(tester, find.text('Férias'));
    await tocar(tester, find.text('Bar do Pátio'));
    expect(find.byType(PainelLugar), findsOneWidget);
    expect(find.byType(TelaExplorar, skipOffstage: false), findsNothing);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    await abrirViagens(tester);
    await tocar(tester, find.text('Férias'));
    await tocar(tester, find.byTooltip('Tirar Bar do Pátio da viagem'));
    expect(aparelho.guardadas.single.lugares, isEmpty);
    expect(find.textContaining('Nenhum lugar ainda'), findsOneWidget);
  });

  testWidgets('lugar de exemplo continua marcado fora da demonstração', (
    tester,
  ) async {
    final selo = find.text('Demonstração');
    await abrirApp(
      tester,
      demo: false,
      viagens: ViagensFalsas([
        criarViagem('v', nome: 'Férias', lugares: [enseadaGuardada]),
        criarViagem(
          'w',
          nome: 'Trabalho',
          lugares: [(ponto: enseada, ficticio: false)],
        ),
      ]),
    );
    await abrirViagens(tester);
    await tocar(tester, find.text('Trabalho'));
    expect(find.text('Bar da Enseada'), findsOneWidget);
    expect(selo, findsNothing);
    await tocar(tester, find.byTooltip('Voltar'));
    await tocar(tester, find.text('Férias'));
    expect(selo, findsOneWidget);
    await tocar(tester, find.text('Bar da Enseada'));
    expect(find.byType(PainelLugar), findsOneWidget);
    // O do lugar e o dos comentários
    expect(selo, findsNWidgets(2));
  });

  testWidgets('guarda junto se o lugar é de demonstração', (tester) async {
    final aparelho = ViagensFalsas([criarViagem('v', nome: 'Férias')]);
    await abrirApp(tester, viagens: aparelho);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar em viagem'));
    await tocar(tester, find.text('Férias'));
    expect(aparelho.guardadas.single.lugares.single.ficticio, isTrue);
  });

  testWidgets('lugar longe do destino abre no mapa em volta dele', (
    tester,
  ) async {
    final longe = PontoInteresse(
      id: 'longe',
      nome: 'Bar da Serra',
      categoria: Categoria.bar,
      local: ondeEstou,
    );
    await abrirApp(
      tester,
      viagens: ViagensFalsas([
        criarViagem(
          'v',
          nome: 'Férias',
          lugares: [(ponto: longe, ficticio: true), enseadaGuardada],
        ),
      ]),
    );
    for (final (nome, local, cabecalho) in [
      ('Bar da Serra', ondeEstou, 'Bar da Serra, lugar guardado'),
      ('Bar da Enseada', rio.centro, 'Rio de Janeiro, RJ'),
    ]) {
      await abrirViagens(tester);
      await tocar(tester, find.text('Férias'));
      await tocar(tester, find.text(nome));
      expect(find.byType(PainelLugar), findsOneWidget);
      expect(find.text('A 0 m'), findsNothing);
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();
      esperarNoMeio(tester, local);
      expect(find.text(cabecalho), findsOneWidget);
    }
  });

  testWidgets('sem viagens, dá para criar a partir do lugar', (tester) async {
    final aparelho = ViagensFalsas();
    await abrirApp(tester, viagens: aparelho);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar em viagem'));
    expect(find.text('Você ainda não criou viagens.'), findsOneWidget);
    await tocar(tester, find.text('Nova viagem'));
    await tester.enterText(find.byType(TextField).last, 'Fim de semana');
    await tocar(tester, find.text('Destino'));
    await tocar(tester, find.text('São Paulo'));
    await escolherDia(tester, 'Ida', 28);
    await escolherDia(tester, 'Volta', 29);
    await tocar(tester, find.text('Salvar viagem'));
    expect(aparelho.guardadas.single.lugares.single.ponto.nome, 'Bar do Pátio');
    expect(find.text('Guardar em viagem'), findsWidgets);
  });

  testWidgets('editar uma viagem que não existe não cria outra', (
    tester,
  ) async {
    await abrirApp(tester, viagens: ViagensFalsas());
    unawaited(
      tester
          .element(find.byType(PainelPesquisa))
          .push(Caminhos.editarViagem('x')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Viagem não encontrada'), findsOneWidget);
    expect(find.text('Salvar viagem'), findsNothing);
  });

  testWidgets('falha ao abrir as viagens avisa e tenta de novo', (
    tester,
  ) async {
    final aparelho = ViagensFalsas([criarViagem('v', nome: 'Férias')])
      ..falha = const FalhaViagem('Não foi possível abrir.');
    await abrirApp(tester, viagens: aparelho);
    await abrirViagens(tester);
    expect(find.text('Não foi possível abrir.'), findsOneWidget);
    aparelho.falha = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(find.text('Férias'), findsOneWidget);
  });

  testWidgets('se não apagou, o motivo aparece em qualquer ponto', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final aparelho = ViagensFalsas([
      criarViagem('v', nome: 'Férias', lugares: _muitos),
    ]);
    await abrirApp(tester, viagens: aparelho);
    await abrirViagens(tester);
    await tocar(tester, find.text('Férias'));
    aparelho.falha = const FalhaViagem('Sem espaço.');
    final motivo = find.text('Sem espaço.').hitTestable();
    await tester.scrollUntilVisible(find.text('Apagar viagem'), 100);
    await tocar(tester, find.text('Apagar viagem'));
    await tocar(tester, find.text('Apagar'));
    expect(motivo, findsOneWidget);
    expect(find.text('Viagem'), findsOneWidget);
  });

  testWidgets('se não guardou, o motivo aparece na folha', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final aparelho = ViagensFalsas([
      criarViagem('v', nome: 'Férias'),
      for (var i = 0; i < 8; i++) criarViagem('$i', nome: 'Outra $i'),
    ]);
    await abrirApp(tester, viagens: aparelho);
    unawaited(
      abrirPainel(tester.element(find.byType(PainelPesquisa)), enseada),
    );
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Guardar em viagem'));
    aparelho.falha = const FalhaViagem('Sem espaço.');
    await tocar(tester, find.text('Férias'));
    expect(find.text('Sem espaço.').hitTestable(), findsOneWidget);
  });

  testWidgets('com texto a 200%, a data é digitada: o calendário não cabe', (
    tester,
  ) async {
    usarTela(tester, const Size(390, 844), texto: 2);
    await abrirApp(tester, viagens: ViagensFalsas());
    await abrirViagens(tester);
    await tocar(tester, find.text('Nova viagem'));
    await tocar(tester, find.text('Ida'));
    expect(find.byType(CalendarDatePicker), findsNothing);
    await tester.enterText(find.byType(TextField).last, '10/01/2027');
    await tocar(tester, find.text('OK'));
    expect(find.textContaining('2027'), findsOneWidget);
  });

  testWidgets('corrigir o que faltava tira o erro da tela', (tester) async {
    await abrirApp(tester, viagens: ViagensFalsas());
    await abrirViagens(tester);
    await tocar(tester, find.text('Nova viagem'));
    await tocar(tester, find.text('Salvar viagem'));
    expect(find.text('Dê um nome à viagem.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Férias');
    await tester.pump();
    expect(find.text('Dê um nome à viagem.'), findsNothing);
  });

  // Medidas de um celular deitado, com o teclado do Android
  for (final texto in const [1.0, 2.0]) {
    testWidgets('deitado a ${texto}x: destino e datas com o teclado', (
      tester,
    ) async {
      usarTela(tester, const Size(915, 411), texto: texto);
      await abrirApp(tester, viagens: ViagensFalsas());
      await abrirViagens(tester);
      await tocar(tester, find.text('Nova viagem'));
      final nome = find.byType(TextField);
      await tester.enterText(nome, 'Recife');
      await tocar(tester, find.text('Destino'));
      await tester.enterText(find.byType(TextField).last, 'recife');
      tester.view.viewInsets = const FakeViewPadding(bottom: 262);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final cidade = find.descendant(
        of: find.byType(LinhaToque),
        matching: find.text('Recife'),
      );
      expect(tester.getRect(cidade.last).top, lessThan(411 - 262));
      await tester.tap(cidade.last);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();

      await tocar(tester, find.text('Ida'));
      esperarTextoInteiro(tester);
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      // Sem o lápis, que abriria o teclado sobre o campo
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // O teclado não volta sozinho para o nome
      expect(tester.testTextInput.isVisible, isFalse);
    });
  }

  testWidgets('texto a 200% em tela pequena cabe em todas as telas', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(
      tester,
      viagens: ViagensFalsas([
        criarViagem('v', nome: 'Férias', lugares: [enseadaGuardada]),
      ]),
    );
    await tocar(tester, explorar);
    esperarTextoInteiro(tester);
    await tocar(tester, find.text('Minhas viagens'));
    esperarTextoInteiro(tester);
    await tocar(tester, find.byType(LinhaToque).last);
    esperarTextoInteiro(tester);
    await tocar(tester, find.byTooltip('Editar viagem'));
    esperarTextoInteiro(tester);
  });
}
