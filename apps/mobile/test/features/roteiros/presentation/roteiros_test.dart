import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/roteiros/presentation/calendario.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiros.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/preferencias.dart';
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

  Finder botao(String nome) => find.widgetWithText(FilledButton, nome);
  Finder dia(String n) =>
      find.descendant(of: find.byType(Calendario), matching: find.text(n));
  final reagendar = botao('Reagendar');
  final apagar = find.text('Apagar roteiro');

  Future<void> pedirRoteiro(WidgetTester tester) async {
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    await tocar(tester, find.text('Montar roteiro'));
    await tocar(tester, botao('Montar roteiro'));
    await tocar(tester, botao('Agendar para outro dia'));
  }

  Future<void> escolherNoCalendario(WidgetTester tester, String n) async {
    await tocar(tester, find.text('Dia'));
    await tester.tap(find.text(n).last);
    await tocar(tester, find.text('OK'));
  }

  Future<void> abrirRoteiros(WidgetTester tester) async {
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tocar(tester, find.text('Meus roteiros'));
    expect(find.byType(TelaRoteiros), findsOneWidget);
  }

  final bar = lugarAberto('bar', Categoria.bar);
  final adulto = lugarAberto('segredo', Categoria.balada, adulto: true);
  // Terça
  final naTerca = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);

  testWidgets('da conversa ao calendário, e continua ao reabrir o app', (
    tester,
  ) async {
    final aparelho = RoteirosFalsos();
    await abrirApp(tester, roteiros: aparelho);
    await pedirRoteiro(tester);
    await tocar(tester, botao('Agendar roteiro'));
    expect(find.text('Escolha o dia.'), findsOneWidget);
    expect(aparelho.guardados, isEmpty);

    await escolherNoCalendario(tester, '29');
    expect(find.text('29/12/2026'), findsOneWidget);
    expect(find.text('Escolha o dia.'), findsNothing);
    await tocar(tester, botao('Agendar roteiro'));
    expect(find.byType(TelaRoteiro), findsOneWidget);
    expect(find.text('Demonstração'), findsOneWidget);
    expect(find.textContaining('Começa na primeira parada'), findsOneWidget);
    expect(find.textContaining('Calculado em 27/12/2026'), findsOneWidget);
    expect(aparelho.guardados.single.dia, (ano: 2026, mes: 12, dia: 29));

    await tocar(
      tester,
      find.text(aparelho.guardados.single.paradas.first.lugar.nome),
    );
    expect(find.byType(PainelLugar), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester, roteiros: aparelho);
    await abrirRoteiros(tester);
    expect(find.text('Próximos'), findsOneWidget);
    expect(find.textContaining('29/12/2026, das'), findsOneWidget);
  });

  testWidgets('de uma cidade, mostra o ponto de partida', (tester) async {
    await abrirApp(tester);
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tester.enterText(find.byType(TextField), 'rio de jan');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Rio de Janeiro').last);
    await pedirRoteiro(tester);
    await escolherNoCalendario(tester, '29');
    await tocar(tester, botao('Agendar roteiro'));
    expect(find.text('Ponto de partida: Rio de Janeiro, RJ'), findsOneWidget);
  });

  testWidgets('hora que já passou é recusada, com o motivo', (tester) async {
    final leitor = tester.ensureSemantics();
    final aparelho = RoteirosFalsos([naTerca]);
    await abrirApp(tester, roteiros: aparelho);
    await abrirRoteiros(tester);
    await tocar(tester, find.text('Bar'));
    await tocar(tester, reagendar);
    await escolherNoCalendario(tester, '27');
    await tocar(tester, botao('Reagendar roteiro'));
    final recado = find.text('Esse horário já passou. Escolha um mais tarde.');
    expect(
      tester.getSemantics(recado),
      isSemantics(
        label: 'Esse horário já passou. Escolha um mais tarde.',
        isLiveRegion: true,
      ),
    );
    expect(aparelho.guardados, [naTerca]);
    leitor.dispose();
  });

  testWidgets('roteiro da IA também se agenda; fechado no dia é trocado', (
    tester,
  ) async {
    final soDomingo = lugarAberto('domingo', Categoria.bar, dias: const [7]);
    final planejador = PlanejadorFalso()
      ..resposta = Ok(
        Plano(
          texto: 'Um bar.',
          paradas: [
            ParadaDoPlano(
              lugar: soDomingo,
              chegada: emSaoPaulo(2026, 12, 27, 21),
              saida: emSaoPaulo(2026, 12, 27, 22),
              motivo: 'Perto.',
              trajeto: Trajeto(
                modo: Transporte.aPe,
                saida: emSaoPaulo(2026, 12, 27, 20, 50),
                chegada: emSaoPaulo(2026, 12, 27, 21),
              ),
            ),
          ],
        ),
      );
    final aparelho = RoteirosFalsos();
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([
        soDomingo,
        lugarAberto('sempre', Categoria.bar, passo: 2),
      ]),
      planejador: planejador,
      roteiros: aparelho,
    );
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    await tester.enterText(find.byType(TextField), 'um bar');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    await tocar(tester, botao('Agendar para outro dia'));
    await escolherNoCalendario(tester, '29');
    await tocar(tester, botao('Agendar roteiro'));
    expect(find.text('Lugar sempre'), findsOneWidget);
    expect(find.textContaining('No lugar de outra'), findsOneWidget);
    expect(find.text('Demonstração'), findsNothing);
    expect(aparelho.guardados.single.ficticio, isFalse);
  });

  testWidgets('sem nada aberto no dia, diz o motivo e não guarda', (
    tester,
  ) async {
    final soTerca = lugarAberto('bar', Categoria.bar, dias: const [2]);
    final aparelho = RoteirosFalsos([
      marcado('1', emSaoPaulo(2026, 12, 29, 19), [soTerca], ficticio: false),
    ]);
    final antes = aparelho.guardados;
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([soTerca]),
      roteiros: aparelho,
    );
    await abrirRoteiros(tester);
    await tocar(tester, find.text('Bar'));
    await tocar(tester, reagendar);
    await escolherNoCalendario(tester, '30');
    await tocar(tester, botao('Reagendar roteiro'));
    expect(find.textContaining('estará aberto nesse dia'), findsOneWidget);
    expect(aparelho.guardados, antes);
  });

  testWidgets('o dia marcado abre a lista dele; outro mês também', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    final emJaneiro = marcado('2', emSaoPaulo(2027, 1, 5, 20), [
      lugarAberto('cine', Categoria.cinema),
    ]);
    await abrirApp(tester, roteiros: RoteirosFalsos([naTerca, emJaneiro]));
    await abrirRoteiros(tester);
    expect(find.text('dezembro de 2026'), findsOneWidget);
    expect(find.bySemanticsLabel('29/12/2026, 1 roteiro'), findsOneWidget);
    expect(
      find.bySemanticsLabel('27/12/2026, hoje, nada marcado'),
      findsOneWidget,
    );
    expect(find.text('Bar'), findsOneWidget);
    expect(find.text('Cinema'), findsOneWidget);

    await tocar(tester, dia('29'));
    expect(find.text('Bar'), findsOneWidget);
    expect(find.text('Cinema'), findsNothing);
    await tocar(tester, dia('30'));
    expect(find.text('Nada marcado neste dia.'), findsOneWidget);

    await tocar(tester, find.byTooltip('Próximo mês'));
    expect(find.text('janeiro de 2027'), findsOneWidget);
    await tocar(tester, dia('5'));
    expect(find.text('Cinema'), findsOneWidget);
    expect(find.text('Bar'), findsNothing);
    await tocar(tester, find.byTooltip('Mês anterior'));
    expect(find.text('dezembro de 2026'), findsOneWidget);
    leitor.dispose();
  });

  testWidgets('fevereiro bissexto tem 29 dias no calendário', (tester) async {
    await abrirApp(tester, agora: emSaoPaulo(2028, 2, 10, 12));
    await abrirRoteiros(tester);
    expect(dia('29'), findsOneWidget);
    expect(dia('30'), findsNothing);
  });

  testWidgets('recalcular atualiza a data; sem conexão, fica como estava', (
    tester,
  ) async {
    final real = marcado('1', naTerca.inicio, [bar], ficticio: false);
    final aparelho = RoteirosFalsos([real]);
    final lugares = LugaresFalsos([bar]);
    await abrirApp(
      tester,
      demo: false,
      agora: emSaoPaulo(2026, 12, 28, 10),
      lugares: lugares,
      roteiros: aparelho,
    );
    await abrirRoteiros(tester);
    await tocar(tester, find.text('Bar'));
    expect(find.textContaining('Calculado em 27/12/2026'), findsOneWidget);
    lugares.resposta = const Erro(FalhaLugares('Sem conexão.'));
    await tocar(tester, find.text('Recalcular'));
    expect(
      find.text('Sem conexão. O roteiro continua como estava.'),
      findsOneWidget,
    );
    expect(aparelho.guardados, [real]);

    lugares.resposta = LugaresFalsos([bar]).resposta;
    await tocar(tester, find.text('Recalcular'));
    expect(find.textContaining('Calculado em 28/12/2026'), findsOneWidget);
    expect(find.textContaining('Sem conexão.'), findsNothing);
  });

  testWidgets('apagar pede confirmação, e falha ao gravar aparece', (
    tester,
  ) async {
    final aparelho = RoteirosFalsos([naTerca]);
    await abrirApp(tester, roteiros: aparelho);
    await abrirRoteiros(tester);
    await tocar(tester, find.text('Bar'));
    await tocar(tester, apagar);
    await tocar(tester, find.text('Cancelar'));
    expect(aparelho.guardados, [naTerca]);

    aparelho.falha = const FalhaRoteiro('Sem espaço no aparelho.');
    await tocar(tester, apagar);
    await tocar(tester, find.text('Apagar'));
    expect(find.text('Sem espaço no aparelho.'), findsOneWidget);
    expect(find.byType(TelaRoteiro), findsOneWidget);

    aparelho.falha = null;
    await tocar(tester, apagar);
    await tocar(tester, find.text('Apagar'));
    expect(aparelho.guardados, isEmpty);
    expect(find.byType(TelaRoteiros), findsOneWidget);
    expect(find.textContaining('Nada marcado ainda'), findsOneWidget);
  });

  testWidgets('lugar adulto escondido: nem nome nem tipo aparecem', (
    tester,
  ) async {
    final aparelho = RoteirosFalsos([
      marcado('1', naTerca.inicio, [adulto]),
    ]);
    await abrirApp(tester, roteiros: aparelho);
    await abrirRoteiros(tester);
    expect(find.textContaining('Balada'), findsNothing);
    await tocar(tester, find.text('Roteiro indisponível'));
    expect(find.textContaining('escolheu esconder'), findsOneWidget);
    expect(find.textContaining('segredo'), findsNothing);
    expect(find.textContaining('Balada'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await abrirApp(
      tester,
      roteiros: aparelho,
      preferencias: PreferenciasFalsas(const FiltroLugares(adultos: true)),
    );
    await abrirRoteiros(tester);
    await tocar(tester, find.text('Balada'));
    expect(find.text('Lugar segredo'), findsOneWidget);
  });

  testWidgets('sem conseguir ler, mostra o erro e tenta de novo', (
    tester,
  ) async {
    final aparelho = RoteirosFalsos([naTerca])
      ..falha = const FalhaRoteiro('Não abriu.');
    await abrirApp(tester, roteiros: aparelho);
    await abrirRoteiros(tester);
    expect(find.text('Não abriu.'), findsOneWidget);
    aparelho.falha = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(find.text('Bar'), findsOneWidget);
  });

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
