import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/calendario_do_aparelho.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  final bar = lugarAberto('bar', Categoria.bar);
  final cine = lugarAberto('cine', Categoria.cinema, passo: 1);
  final enviar = find.text('Enviar ao calendário');
  const enviado = 'Enviado ao calendário';

  /// Na folha, por cima da tela do roteiro.
  Finder parada(String nome) => find.text(nome).last;

  Future<void> abrirRoteiro(
    WidgetTester tester,
    RoteiroAgendado r, {
    CalendarioFalso? calendario,
    RoteirosFalsos? aparelho,
    DateTime? agora,
  }) async {
    await abrirApp(
      tester,
      demo: r.ficticio,
      agora: agora,
      lugares: r.ficticio ? null : LugaresFalsos([bar, cine]),
      roteiros: aparelho ?? RoteirosFalsos([r]),
      calendario: calendario,
    );
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tocar(tester, find.text('Meus roteiros'));
    await tocar(tester, find.textContaining('${r.paradas.length} parada').last);
  }

  final inicio = emSaoPaulo(2026, 12, 29, 19);
  final real = marcado('1', inicio, [bar, cine], ficticio: false);

  testWidgets('cada parada vira um evento, e a tela diz "Enviado"', (
    tester,
  ) async {
    final calendario = CalendarioFalso();
    final aparelho = RoteirosFalsos([real]);
    await abrirRoteiro(
      tester,
      real,
      calendario: calendario,
      aparelho: aparelho,
    );
    await tocar(tester, enviar);
    expect(calendario.abertos, isEmpty);
    await tocar(tester, parada('Lugar bar'));
    expect(find.textContaining(enviado), findsOneWidget);
    await tocar(tester, parada('Lugar cine'));
    expect(find.textContaining(enviado), findsNWidgets(2));
    expect(find.textContaining('Adicionado'), findsNothing);
    expect(
      [for (final e in calendario.abertos) (e.titulo, e.inicio, e.fim)],
      [
        ('Lugar bar', inicio, inicio.add(const Duration(hours: 1))),
        (
          'Lugar cine',
          inicio.add(const Duration(minutes: 75)),
          inicio.add(const Duration(minutes: 135)),
        ),
      ],
    );
    expect(
      calendario.abertos.first.descricao,
      'Roteiro do Kairos: Bar e cinema',
    );
    expect(aparelho.guardados.single.enviados, hasLength(2));
    expect(aparelho.guardados.single.paradas, real.paradas);
  });

  testWidgets('cancelar ou falhar não altera nada', (tester) async {
    final calendario = CalendarioFalso()..resposta = const Ok(false);
    final aparelho = RoteirosFalsos([real]);
    await abrirRoteiro(
      tester,
      real,
      calendario: calendario,
      aparelho: aparelho,
    );
    await tocar(tester, enviar);
    await tocar(tester, parada('Lugar bar'));
    expect(find.textContaining(enviado), findsNothing);
    calendario.resposta = const Erro(FalhaCalendario('Sem calendário.'));
    await tocar(tester, parada('Lugar bar'));
    expect(find.text('Sem calendário.'), findsOneWidget);
    expect(aparelho.guardados, [real]);

    calendario.resposta = const Ok(true);
    await tocar(tester, parada('Lugar bar'));
    expect(find.text('Sem calendário.'), findsNothing);
    expect(find.textContaining(enviado), findsOneWidget);
  });

  testWidgets('sem conseguir anotar o envio, não convida a repetir', (
    tester,
  ) async {
    final aparelho = RoteirosFalsos([real]);
    await abrirRoteiro(tester, real, aparelho: aparelho);
    await tocar(tester, enviar);
    aparelho.falha = const FalhaRoteiro('Tente de novo.');
    await tocar(tester, parada('Lugar bar'));
    expect(find.textContaining('Confira lá antes'), findsOneWidget);
    expect(find.text('Tente de novo.'), findsNothing);
  });

  testWidgets('enviar de novo avisa que pode duplicar', (tester) async {
    final calendario = CalendarioFalso();
    await abrirRoteiro(
      tester,
      real.comEnvio(real.paradas.first),
      calendario: calendario,
    );
    await tocar(tester, enviar);
    expect(find.textContaining('mudou depois do envio'), findsNothing);
    await tocar(tester, parada('Lugar bar'));
    expect(find.textContaining('dois eventos iguais'), findsOneWidget);
    await tocar(tester, find.text('Cancelar'));
    expect(calendario.abertos, isEmpty);
    await tocar(tester, parada('Lugar bar'));
    await tocar(tester, find.text('Enviar de novo'));
    expect(calendario.abertos, hasLength(1));
  });

  testWidgets('recalcular depois do envio avisa dos eventos antigos', (
    tester,
  ) async {
    await abrirRoteiro(tester, real.comEnvio(real.paradas.first));
    await tocar(tester, find.text('Reagendar'));
    await tocar(tester, find.text('Dia'));
    await tester.tap(find.text('30').last);
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Reagendar roteiro').last);
    await tocar(tester, enviar);
    expect(find.textContaining('mudou depois do envio'), findsOneWidget);
    expect(find.textContaining(enviado), findsNothing);
    await tocar(tester, find.byTooltip('Fechar'));
    await tocar(tester, find.text('Apagar roteiro'));
    expect(
      find.textContaining('salvou no calendário continua lá'),
      findsOneWidget,
    );
  });

  testWidgets('dois toques seguidos abrem o calendário uma vez', (
    tester,
  ) async {
    final espera = Completer<void>();
    final calendario = CalendarioFalso()..espera = espera;
    await abrirRoteiro(tester, real, calendario: calendario);
    await tocar(tester, enviar);
    await tocar(tester, parada('Lugar bar'));
    await tocar(tester, parada('Lugar cine'));
    expect(calendario.abertos, hasLength(1));
    espera.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining(enviado), findsOneWidget);
  });

  testWidgets('o de demonstração leva o selo no nome do evento', (
    tester,
  ) async {
    final calendario = CalendarioFalso();
    await abrirRoteiro(
      tester,
      marcado('1', inicio, [bar]),
      calendario: calendario,
    );
    final selos = find.text('Demonstração').evaluate().length;
    await tocar(tester, enviar);
    expect(find.text('Demonstração'), findsNWidgets(selos + 1));
    await tocar(tester, parada('Lugar bar'));
    expect(calendario.abertos.single.titulo, 'Demonstração: Lugar bar');
  });

  testWidgets('com lugar escondido, não dá para enviar', (tester) async {
    await abrirRoteiro(
      tester,
      marcado('1', inicio, [
        lugarAberto('segredo', Categoria.balada, adulto: true),
      ]),
    );
    expect(find.text('Roteiro indisponível'), findsOneWidget);
    expect(enviar, findsNothing);
  });

  testWidgets('só o que ainda vai começar', (tester) async {
    await abrirRoteiro(
      tester,
      real,
      agora: inicio.add(const Duration(minutes: 10)),
    );
    expect(find.text('Recalcular'), findsOneWidget);
    expect(enviar, findsNothing);
  });

  testWidgets('a folha cabe inteira em tela pequena a 200%', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(
      tester,
      roteiros: RoteirosFalsos([
        marcado('1', inicio, [bar]),
      ]),
    );
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    Future<void> rolar(Finder alvo) async {
      await tester.scrollUntilVisible(
        alvo,
        80,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
    }

    await rolar(find.text('Meus roteiros'));
    await tocar(tester, find.text('Meus roteiros'));
    await rolar(find.text('Bar'));
    await tocar(tester, find.text('Bar'));
    await rolar(enviar);
    await tocar(tester, enviar);
    esperarTextoInteiro(tester);
    await rolar(parada('Lugar bar'));
    esperarTextoInteiro(tester);
  });
}
