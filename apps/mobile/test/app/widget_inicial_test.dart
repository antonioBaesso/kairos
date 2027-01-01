import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/favoritos/presentation/tela_favoritos.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:material_ui/material_ui.dart';

import '../apoio/abrir_app.dart';
import '../apoio/falsos.dart';
import '../apoio/preferencias.dart';
import '../apoio/roteiros.dart';
import '../apoio/tela_inicial.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final adulto = lugarAberto('segredo', Categoria.balada, adulto: true);
  final naTerca = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
  final secreto = marcado('2', emSaoPaulo(2026, 12, 28, 19), [adulto]);
  List<Object?> ids(TelaInicialFalsa t) => [
    for (final r in t.roteiros) r['id'],
  ];

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('o widget abre o roteiro, e voltar leva ao mapa', (tester) async {
    final tela = TelaInicialFalsa(pedido: '/roteiros/1');
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      telaInicial: tela,
    );
    await tester.pumpAndSettle();
    expect(find.byType(TelaRoteiro), findsOneWidget);
    expect(find.textContaining('29/12/2026'), findsWidgets);
    await tocar(tester, find.byTooltip('Voltar'));
    expect(find.byType(TelaMapa), findsOneWidget);
  });

  testWidgets('com o app aberto, fecha o que estiver na frente', (
    tester,
  ) async {
    final tela = TelaInicialFalsa();
    await abrirApp(tester, telaInicial: tela);
    await tocar(tester, find.text('Bar do Pátio'));
    expect(find.byType(PainelLugar), findsOneWidget);
    tela.tocar('/favoritos');
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsNothing);
    expect(find.byType(TelaFavoritos), findsOneWidget);
    tela.tocar('/favoritos');
    await tester.pumpAndSettle();
    tela.tocar('/');
    await tester.pumpAndSettle();
    expect(find.byType(TelaFavoritos), findsNothing);
    expect(find.byType(TelaMapa), findsOneWidget);
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    tela.tocar('/memoria');
    await tester.pumpAndSettle();
    expect(find.byType(TelaAssistente), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('apagar o roteiro tira do widget', (tester) async {
    final tela = TelaInicialFalsa(pedido: '/roteiros/1');
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      telaInicial: tela,
    );
    await tester.pumpAndSettle();
    expect(ids(tela), ['1']);
    expect(tela.mostrados.last['demonstracao'], isTrue);
    await tocar(tester, find.text('Apagar roteiro'));
    await tocar(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Apagar'),
      ),
    );
    expect(ids(tela), isEmpty);
  });

  testWidgets('reagendar muda a data no widget', (tester) async {
    final tela = TelaInicialFalsa(pedido: '/roteiros/1');
    final real = marcado('1', naTerca.inicio, [bar], ficticio: false);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      roteiros: RoteirosFalsos([real]),
      telaInicial: tela,
    );
    await tester.pumpAndSettle();
    expect(tela.roteiros.single['quando'], startsWith('29/12/2026'));
    expect(tela.mostrados.last['demonstracao'], isFalse);
    await tocar(tester, find.text('Reagendar'));
    await tocar(tester, find.text('Dia'));
    await tester.tap(find.text('30').last);
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Reagendar roteiro').last);
    expect(tela.roteiros.single['quando'], startsWith('30/12/2026'));
  });

  testWidgets('proibir +18 tira do widget o roteiro com lugar adulto', (
    tester,
  ) async {
    final tela = TelaInicialFalsa();
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca, secreto]),
      preferencias: PreferenciasFalsas(const FiltroLugares(adultos: true)),
      telaInicial: tela,
    );
    expect(ids(tela), ['2', '1']);
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Mostrar lugares adultos'));
    expect(ids(tela), ['1']);
    expect('${tela.mostrados.last}', isNot(contains('segredo')));
  });

  testWidgets('se os roteiros não abrem, o widget não guarda os antigos', (
    tester,
  ) async {
    final tela = TelaInicialFalsa();
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca])
        ..falha = const FalhaRoteiro('Sem acesso.'),
      telaInicial: tela,
    );
    expect(ids(tela), isEmpty);
  });

  testWidgets('voltar ao app e trocar a língua atualizam o widget', (
    tester,
  ) async {
    final tela = TelaInicialFalsa();
    final relogio = RelogioParado(noiteDeDomingo);
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      telaInicial: tela,
      relogioDoTeste: relogio,
    );
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pumpAndSettle();
    expect(tela.roteiros.single['quando'], startsWith('Dec 29, 2026'));

    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pump();
    relogio.hora = naTerca.fim;
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pump();
    await tester.pump();
    expect(ids(tela), isEmpty);
  });
}
