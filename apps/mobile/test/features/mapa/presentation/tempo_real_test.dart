import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/bolhas/camada_bolhas.dart';
import 'package:kairos/features/mapa/presentation/textos.dart';
import 'package:kairos/features/mapa/presentation/widgets/recado_lugares.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

void main() {
  const semRede = FalhaLugares('Sem conexão com a internet.');
  final hora = horaEscrita(noiteDeDomingo);

  testWidgets('em demonstração, o relógio abre e fecha os lugares', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    // 23h59 em São Paulo: o Bar do Pátio fecha à meia-noite
    final inicio = DateTime.utc(2026, 12, 28, 2, 59);
    final antes = tester.binding.clock.now();
    await abrirApp(
      tester,
      relogioDoTeste: RelogioDoTeste(
        inicio,
        () => tester.binding.clock.now().difference(antes),
      ),
    );
    final bar = RegExp('^Bar do Pátio, bar, .* aberto');
    expect(find.bySemanticsLabel(bar), findsOneWidget);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    expect(find.text('Aberto até 0:00'), findsOneWidget);

    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('Aberto até 0:00'), findsNothing);
    expect(find.text('Fechado, abre hoje às 17:00'), findsOneWidget);
    leitor.dispose();
  });

  testWidgets('sem conexão: mantém as bolhas, avisa e mostra a hora', (
    tester,
  ) async {
    final lugares = LugaresFalsos(await exemplos());
    await abrirApp(tester, lugares: lugares);
    expect(find.text('Atualizado às $hora'), findsOneWidget);
    final bolhas = find.byType(BolhaLugar).evaluate().length;
    expect(bolhas, greaterThan(1));

    lugares
      ..resposta = const Erro(semRede)
      ..derrubar(semRede);
    await tester.pump();
    await tester.pump();
    expect(find.byType(BolhaLugar), findsAtLeast(bolhas - 1));
    final aviso = find.text(
      'Sem conexão com a internet. Mostrando os lugares das $hora.',
    );
    expect(aviso, findsOneWidget);
    for (final bolha in find.byType(BolhaLugar).evaluate()) {
      final area = tester.getRect(find.byWidget(bolha.widget));
      expect(area.overlaps(tester.getRect(aviso)), isFalse);
    }

    lugares.resposta = LugaresFalsos(await exemplos()).resposta;
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(aviso, findsNothing);
    expect(tester.getSize(find.byType(RecadoLugares)).height, 0);
  });

  testWidgets('o mapa segue quem anda, menos se a pessoa o arrastou', (
    tester,
  ) async {
    final local = LocalizacaoFalsa();
    await abrirApp(tester, localizacao: local);
    MapCamera camera() =>
        MapCamera.of(tester.element(find.byType(CamadaBolhas)));
    Future<void> andar(double metros) async {
      local.passos.add(
        Ok(Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng)),
      );
      await tester.pump();
      await tester.pump();
    }

    await andar(100);
    esperarNoMeio(
      tester,
      Coordenada(ondeEstou.lat + 100 / 111195, ondeEstou.lng),
    );

    await tester.drag(find.byType(FlutterMap), const Offset(60, 80));
    await tester.pumpAndSettle();
    final arrastado = camera().center;
    await andar(200);
    expect(camera().center, arrastado);
  });

  testWidgets('GPS desligado durante o uso: avisa e mantém o mapa', (
    tester,
  ) async {
    final local = LocalizacaoFalsa();
    await abrirApp(tester, localizacao: local);
    const aviso =
        'A localização do aparelho está desligada. '
        'Mostrando sua última posição.';
    local.passos.add(
      const Erro(
        FalhaLocalizacao(
          MotivoSemLocalizacao.gpsDesligado,
          'A localização do aparelho está desligada.',
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(aviso), findsOneWidget);
    expect(find.text('Sua última posição'), findsOneWidget);
    expect(find.byType(BolhaLugar), findsWidgets);

    local.passos.add(const Ok(ondeEstou));
    await tester.pump();
    await tester.pump();
    expect(find.text(aviso), findsNothing);
    expect(find.text('Perto de você'), findsOneWidget);
  });

  testWidgets('no fundo, desliga a conexão; ao voltar, religa', (tester) async {
    final lugares = LugaresFalsos();
    await abrirApp(tester, lugares: lugares);
    expect(lugares.conexoes, hasLength(1));
    for (final e in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
    await tester.pump();
    expect(lugares.conexoes, isEmpty);
    for (final e in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(e);
    }
    await tester.pump();
    expect(lugares.conexoes, hasLength(1));
  });
}
