import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/bolhas/camada_bolhas.dart';
import 'package:kairos/features/mapa/presentation/bolhas/flutuacao.dart';
import 'package:kairos/features/mapa/presentation/widgets/mapa_base.dart';
import 'package:latlong2/latlong.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

/// Lugar ao norte (positivo) ou ao sul da pessoa.
PontoInteresse _lugar(
  String nome,
  double metros, {
  Uri? foto,
  Categoria categoria = Categoria.bar,
  Horario? horario,
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: categoria,
  local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
  foto: foto,
  horario: horario,
);

void main() {
  final sempre = Horario(
    fusoMinutos: 0,
    periodos: [for (var d = 1; d <= 7; d++) Periodo(dia: d, abre: 0, fecha: 0)],
  );
  final bolhas = find.byType(BolhaLugar);
  Finder icone(Icones i) =>
      find.byWidgetPredicate((w) => w is Icone && w.icone == i);
  MapController controle(WidgetTester tester) =>
      MapController.of(tester.element(find.byType(CamadaBolhas)));

  testWidgets('demonstração mostra os lugares com foto e selo', (tester) async {
    await abrirApp(tester);
    expect(bolhas, findsAtLeast(3));
    expect(find.text('Bar do Pátio'), findsOneWidget);
    expect(find.text('Demonstração'), findsOneWidget);
    expect(find.byType(Image), findsAtLeast(2));
  });

  testWidgets('lugares fictícios do servidor também trazem o selo', (
    tester,
  ) async {
    final lugares = LugaresFalsos()
      ..resposta = Ok(
        LugaresProximos(
          lugares: [_lugar('Bar', 900)],
          atualizadoEm: noiteDeDomingo,
          demonstracao: true,
          atribuicoes: const [
            '© colaboradores do OpenStreetMap',
            'Agenda da Cidade',
          ],
        ),
      );
    await abrirApp(tester, demo: false, lugares: lugares);
    expect(find.text('Demonstração'), findsOneWidget);
    // O crédito do mapa e o dos lugares são o mesmo, e aparece uma vez
    expect(
      find.text('© colaboradores do OpenStreetMap · Agenda da Cidade'),
      findsOneWidget,
    );
  });

  testWidgets('película e ícone; sem foto, cor e ícone grande', (tester) async {
    await abrirApp(
      tester,
      lugares: LugaresFalsos([
        _lugar('Com foto', 900, foto: Uri.parse('demo:bar')),
        _lugar('Sem foto', -900, categoria: Categoria.cinema),
      ]),
    );
    final peliculas = tester
        .widgetList<CustomPaint>(
          find.descendant(of: bolhas, matching: find.byType(CustomPaint)),
        )
        .where((p) => p.foregroundPainter is PeliculaBolha);
    expect(peliculas, hasLength(2));
    final semFoto = find.ancestor(of: icone(Icones.cinema), matching: bolhas);
    expect(
      find.descendant(of: semFoto, matching: find.byType(Image)),
      findsNothing,
    );
    expect(tester.widget<Icone>(icone(Icones.cinema)).tamanho, greaterThan(20));
    final comFoto = find.ancestor(of: find.byType(Image), matching: bolhas);
    final selo = find.descendant(of: comFoto, matching: icone(Icones.bar));
    expect(tester.widget<Icone>(selo).tamanho, 12);
  });

  testWidgets('foto que não abre vira cor e ícone', (tester) async {
    await abrirApp(
      tester,
      lugares: LugaresFalsos([
        _lugar('Quebrada', 900, foto: Uri.parse('demo:nao-existe')),
      ]),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Um ícone só, o grande
    expect(tester.widget<Icone>(icone(Icones.bar)).tamanho, greaterThan(20));
  });

  testWidgets('leitor de tela lê nome, categoria, distância e situação', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(
      tester,
      lugares: LugaresFalsos([
        _lugar('Bar do Zé', 1100, horario: sempre),
        _lugar(
          'Cine',
          -900,
          categoria: Categoria.cinema,
          horario: const Horario(fusoMinutos: 0, periodos: []),
        ),
      ]),
    );
    for (final frase in [
      'Bar do Zé, bar, a 1,1 quilômetros, aberto',
      'Cine, cinema, a 900 metros, fechado',
    ]) {
      expect(find.bySemanticsLabel(frase), findsOneWidget, reason: frase);
    }
    leitor.dispose();
  });

  testWidgets('arrastar e aproximar o mapa reposiciona as bolhas', (
    tester,
  ) async {
    await abrirApp(tester, lugares: LugaresFalsos([_lugar('Bar', 900)]));
    final antes = tester.getCenter(bolhas);

    await tester.dragFrom(const Offset(100, 450), const Offset(60, 60));
    await tester.pump();
    final arrastada = tester.getCenter(bolhas);
    expect(arrastada.dx, greaterThan(antes.dx + 20));
    expect(arrastada.dy, greaterThan(antes.dy + 20));

    final c = controle(tester);
    c.move(c.camera.center, 15);
    await tester.pump();
    expect(tester.getCenter(bolhas).dy, lessThan(arrastada.dy - 20));
  });

  testWidgets('longe da pessoa, as bolhas partem do ponto que está na tela', (
    tester,
  ) async {
    final bar = _lugar('Bar', 6000);
    await abrirApp(tester, lugares: LugaresFalsos([bar]));
    final c = controle(tester);
    c.move(LatLng(bar.local.lat - 0.007, bar.local.lng), c.camera.zoom);
    await tester.pump();
    expect(bolhas, findsOneWidget);
    expect(find.text('+1'), findsNothing);
    // A distância escrita continua sendo até a pessoa
    expect(find.text('6 km'), findsOneWidget);
  });

  group('movimento', () {
    double altura(WidgetTester tester) => tester.getCenter(bolhas).dy;

    testWidgets('as bolhas balançam até 4 dp, sem reconstruir o mapa', (
      tester,
    ) async {
      await abrirApp(
        tester,
        movimento: true,
        lugares: LugaresFalsos([_lugar('Bar', 900)]),
      );
      // Elas chegam ao lugar, e daí em diante só balançam
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      final reconstruidos = <Type>{};
      debugOnRebuildDirtyWidget = (e, _) =>
          reconstruidos.add(e.widget.runtimeType);
      final alturas = <double>[];
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        alturas.add(altura(tester));
      }
      debugOnRebuildDirtyWidget = null;

      alturas.sort();
      expect(
        alturas.last - alturas.first,
        inInclusiveRange(7, 2 * Flutuacao.alcance + 0.01),
      );
      expect(reconstruidos, isNotEmpty);
      for (final tipo in [FlutterMap, MapaBase, CamadaBolhas, BolhaLugar]) {
        expect(reconstruidos, isNot(contains(tipo)));
      }
      await tester.pumpWidget(const SizedBox());
    });

    for (final (sistema, ajuste) in [
      ('Android', const FakeAccessibilityFeatures(disableAnimations: true)),
      ('iOS', const FakeAccessibilityFeatures(reduceMotion: true)),
    ]) {
      testWidgets('com "reduzir movimento" do $sistema, ficam paradas', (
        tester,
      ) async {
        await abrirApp(
          tester,
          movimento: true,
          lugares: LugaresFalsos([_lugar('Bar', 900)]),
        );
        tester.platformDispatcher.accessibilityFeaturesTestValue = ajuste;
        await tester.pump();
        final antes = altura(tester);
        await tester.pump(const Duration(milliseconds: 1300));
        expect(altura(tester), antes);
        expect(tester.hasRunningAnimations, isFalse);
      });
    }
  });

  testWidgets('foto da internet passa pelo leitor injetado', (tester) async {
    final pedidas = <Uri>[];
    final endereco = Uri.parse('https://exemplo.com/bar.jpg');
    await abrirApp(
      tester,
      fotos: (uri) {
        pedidas.add(uri);
        return imagemFalsa;
      },
      lugares: LugaresFalsos([_lugar('Bar', 900, foto: endereco)]),
    );
    expect(pedidas.toSet(), {endereco});
  });

  testWidgets('arrastando a pessoa até a borda, nenhuma bolha some', (
    tester,
  ) async {
    usarTela(tester, const Size(390, 844));
    await abrirApp(tester);
    final c = controle(tester);
    final inicio = c.camera.center;
    for (var dx = 100.0; dx <= 160; dx += 10) {
      final x = c.camera.projectAtZoom(inicio) + Offset(dx, 0);
      c.move(c.camera.unprojectAtZoom(x), c.camera.zoom);
      await tester.pump();
      expect(bolhas, findsAtLeast(2), reason: 'arrastado $dx');
    }
  });

  testWidgets('com a tela deitada, ainda há bolhas em volta da pessoa', (
    tester,
  ) async {
    usarTela(tester, const Size(914, 411));
    await abrirApp(tester);
    expect(bolhas, findsAtLeast(2));
  });

  testWidgets('texto a 200% e nome longo: legível e sem invadir o crédito', (
    tester,
  ) async {
    usarTela(tester, const Size(390, 844), texto: 2);
    await abrirApp(
      tester,
      lugares: LugaresFalsos([
        _lugar('Restaurante e Pizzaria Bela Vista do Mirante', 2900),
        _lugar('Bar do Zé', -600),
      ]),
    );
    expect(tester.takeException(), isNull);
    final nome = find.textContaining('Restaurante');
    // 11 a 200%, encolhido no máximo a 80%
    expect(tester.getRect(nome).height, greaterThan(18));
    final credito = tester.getRect(find.textContaining('OpenStreetMap'));
    // O segundo lugar pode virar grupo, se não couber
    final textos = find.descendant(
      of: find.byType(CamadaBolhas),
      matching: find.byType(Text),
    );
    expect(textos, findsAtLeast(3));
    for (var i = 0; i < textos.evaluate().length; i++) {
      expect(tester.getRect(textos.at(i)).overlaps(credito), isFalse);
    }
  });

  testWidgets('tela deitada pequena a 200%: o cabeçalho cabe', (tester) async {
    usarTela(tester, const Size(568, 320), texto: 2);
    await abrirApp(tester);
    esperarTextoInteiro(tester);
  });

  testWidgets('texto acima de 200%, como no iOS, não estoura a bolha', (
    tester,
  ) async {
    usarTela(tester, const Size(800, 1200), texto: 3.1);
    await abrirApp(tester, lugares: LugaresFalsos([_lugar('Bar', -900)]));
    expect(tester.takeException(), isNull);
    expect(bolhas, findsOneWidget);
    final area = find.ancestor(of: bolhas, matching: find.byType(Positioned));
    expect(
      tester.getRect(find.text('900 m')).bottom,
      lessThanOrEqualTo(tester.getRect(area.first).bottom),
    );
  });

  testWidgets('carregando, vazio e erro têm recado, com o mapa à vista', (
    tester,
  ) async {
    final lugares = LugaresFalsos()..espera = Completer<void>();
    final vazio = lugares.resposta;
    lugares.resposta = const Erro(FalhaLugares('Fora do ar.'));
    await abrirApp(tester, lugares: lugares);
    expect(find.text('Buscando lugares…'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);

    await tester.pump(const Duration(seconds: 8));
    expect(find.textContaining('Acordando o servidor'), findsOneWidget);

    lugares.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Fora do ar.'), findsOneWidget);

    lugares.resposta = vazio;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum lugar encontrado por aqui.'), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
  });
}
