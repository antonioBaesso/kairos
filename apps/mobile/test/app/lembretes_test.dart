import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:material_ui/material_ui.dart';

import '../apoio/abrir_app.dart';
import '../apoio/lembretes.dart';
import '../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final naTerca = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
  final opcao = find.widgetWithText(SwitchListTile, 'Lembretes dos roteiros');
  bool ligada(WidgetTester t) => t.widget<SwitchListTile>(opcao).value;

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('ao abrir, marca os avisos; apagar o roteiro tira os dele', (
    tester,
  ) async {
    final avisos = NotificadorFalso(pedido: '/roteiros/1');
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      notificador: avisos,
    );
    await tester.pumpAndSettle();
    expect(avisos.trocas.last, hasLength(2));
    expect(avisos.pedidos, 0, reason: 'abrir o app não pede permissão');
    // O toque no aviso abriu o roteiro dele
    expect(find.byType(TelaRoteiro), findsOneWidget);
    expect(find.text('Um dia e duas horas antes'), findsOneWidget);
    await tocar(tester, find.text('Apagar roteiro'));
    await tocar(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Apagar'),
      ),
    );
    expect(avisos.trocas.last, isEmpty);
  });

  testWidgets('com o app aberto, o toque leva ao roteiro, e só a ele', (
    tester,
  ) async {
    final avisos = NotificadorFalso();
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      notificador: avisos,
    );
    avisos.tocar('/configuracoes');
    await tester.pumpAndSettle();
    expect(find.byType(TelaMapa), findsOneWidget);
    avisos.tocar('/roteiros/1');
    await tester.pumpAndSettle();
    expect(find.byType(TelaRoteiro), findsOneWidget);
  });

  testWidgets('agendar pede a permissão; recusada, o roteiro fica e diz', (
    tester,
  ) async {
    final avisos = NotificadorFalso(permite: false, aceita: false);
    final roteiros = RoteirosFalsos();
    await abrirApp(tester, roteiros: roteiros, notificador: avisos);
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    await tocar(tester, find.text('Montar roteiro'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Montar roteiro'));
    expect(avisos.pedidos, 0);
    await tocar(tester, find.text('Agendar para outro dia'));
    await tocar(tester, find.text('Dia'));
    await tester.tap(find.text('29').last);
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Agendar roteiro'));
    expect(roteiros.guardados, hasLength(1));
    expect(avisos.pedidos, 1);
    expect(find.byType(TelaRoteiro), findsOneWidget);
    expect(find.text('Desligados. Toque para ligar.'), findsOneWidget);
  });

  testWidgets('nas configurações, desligar tira os avisos; ligar os marca', (
    tester,
  ) async {
    final avisos = NotificadorFalso();
    final escolha = LembretesFalsos();
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      notificador: avisos,
      lembretes: escolha,
    );
    await tocar(tester, find.byTooltip('Configurações'));
    expect(ligada(tester), isTrue);
    await tocar(tester, opcao);
    expect(ligada(tester), isFalse);
    expect(escolha.liga, isFalse);
    expect(avisos.trocas.last, isEmpty);
    await tocar(tester, opcao);
    expect(ligada(tester), isTrue);
    expect(avisos.trocas.last, hasLength(2));
    escolha.quebra = true;
    await tocar(tester, opcao);
    expect(ligada(tester), isTrue);
    expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
  });

  testWidgets('se não deu para marcar, tenta de novo ao voltar ao app', (
    tester,
  ) async {
    final avisos = NotificadorFalso()..quebra = true;
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([naTerca]),
      notificador: avisos,
    );
    await tester.pumpAndSettle();
    final antes = avisos.trocas.length;
    avisos.quebra = false;
    void ir(AppLifecycleState s) =>
        tester.binding.handleAppLifecycleStateChanged(s);
    ir(AppLifecycleState.inactive);
    ir(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    expect(avisos.trocas, hasLength(antes + 1));
    expect(avisos.trocas.last, hasLength(2));
    // Marcado, não repete
    ir(AppLifecycleState.inactive);
    ir(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(avisos.trocas, hasLength(antes + 1));
  });

  testWidgets('sem permissão, explica e leva aos ajustes do aparelho', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final avisos = NotificadorFalso(permite: false, aceita: false);
    await abrirApp(tester, notificador: avisos);
    await tocar(tester, find.byTooltip('Configurações'));
    await tester.dragUntilVisible(
      opcao,
      find.byType(ListView),
      const Offset(0, -80),
    );
    expect(ligada(tester), isFalse);
    await tocar(tester, opcao);
    expect(ligada(tester), isFalse);
    expect(find.textContaining('estão desligadas'), findsOneWidget);
    await tocar(tester, find.text('Abrir ajustes do aparelho'));
    expect(avisos.ajustes, 1);
    // A pessoa liga nos ajustes e volta ao app
    avisos.permite = true;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('estão desligadas'), findsNothing);
    // Sem o recado, a lista encolheu, e a opção ficou para cima
    await tester.dragUntilVisible(
      opcao,
      find.byType(ListView),
      const Offset(0, 80),
    );
    expect(ligada(tester), isTrue);
    esperarTextoInteiro(tester);
  });
}
