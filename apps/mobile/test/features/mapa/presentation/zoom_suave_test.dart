import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_com_rotulo.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/bolhas/camada_bolhas.dart';
import 'package:kairos/features/mapa/presentation/bolhas/flutuacao.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

/// Espalhados em volta da pessoa, sempre iguais, de 150 m a 3,7 km.
final _lugares = [
  for (var i = 0; i < 100; i++)
    PontoInteresse(
      id: 'l$i',
      nome: 'Lugar $i',
      categoria: Categoria.values[i % Categoria.values.length],
      local: Coordenada(
        ondeEstou.lat + cos(i * 2.4) * (150 + 36 * i) / 111195,
        ondeEstou.lng + sin(i * 2.4) * (150 + 36 * i) / 102000,
      ),
    ),
];

typedef _Vista = ({Offset centro, double opacidade});

void main() {
  const quadro = Duration(milliseconds: 16);
  MapController controle(WidgetTester tester) =>
      MapController.of(tester.element(find.byType(CamadaBolhas)));

  /// O que se vê de cada bolha, com todas as transparências somadas.
  Map<String, _Vista> ver(WidgetTester tester) => {
    for (final e in find.byType(BolhaLugar).evaluate())
      (e.widget as BolhaLugar).lugar.id: (
        centro: tester.getCenter(find.byWidget(e.widget)),
        opacidade: () {
          var total = 1.0;
          e.visitAncestorElements((pai) {
            total *= switch (pai.widget) {
              Opacity(:final opacity) => opacity,
              FadeTransition(:final opacity) => opacity.value,
              _ => 1,
            };
            return pai.widget is! CamadaBolhas;
          });
          return total;
        }(),
      ),
  };

  Future<void> abrir(WidgetTester tester, {bool movimento = true}) async {
    await abrirApp(
      tester,
      movimento: movimento,
      lugares: LugaresFalsos(_lugares),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// Aproxima [zoom] com o dedo em [foco], andando [anda] junto.
  void gesto(MapController c, Offset foco, double zoom, Offset anda) {
    final ponto = c.camera.screenOffsetToLatLng(foco);
    final z = c.camera.zoom + zoom;
    final meio = c.camera.nonRotatedSize.center(Offset.zero);
    c.move(
      c.camera.unprojectAtZoom(
        c.camera.projectAtZoom(ponto, z) - foco - anda + meio,
        z,
      ),
      z,
    );
  }

  for (final (nome, foco, zoom, anda) in const [
    ('aproximar no centro', Offset(195, 400), 0.02, Offset.zero),
    ('pinça fora do centro', Offset(90, 250), 0.02, Offset(1, 1)),
    ('afastar fora do centro', Offset(300, 250), -0.03, Offset(-1, 1)),
    ('arrastar para longe', Offset(195, 400), 0.0, Offset(4, 3)),
  ]) {
    testWidgets('$nome: nenhuma bolha salta nem fica piscando', (tester) async {
      await abrir(tester);
      final c = controle(tester);
      var antes = ver(tester);
      var camera = c.camera;
      var salto = 0.0;
      var opacidadeAoSumir = 0.0;
      var sumicos = 0;
      for (var i = 0; i < 80; i++) {
        gesto(c, foco, zoom, anda);
        await tester.pump(quadro);
        final agora = ver(tester);
        for (final MapEntry(key: id, value: v) in antes.entries) {
          final depois = agora[id];
          if (depois == null) {
            sumicos++;
            opacidadeAoSumir = max(opacidadeAoSumir, v.opacidade);
            continue;
          }
          final levada = c.camera.latLngToScreenOffset(
            camera.screenOffsetToLatLng(v.centro),
          );
          salto = max(
            salto,
            min(
              (depois.centro - levada).distance,
              (depois.centro - v.centro).distance,
            ),
          );
        }
        antes = agora;
        camera = c.camera;
      }
      // Refazendo a arrumação a cada quadro, eram 184 dp e 75 sumiços
      expect(salto, lessThan(30), reason: 'dp em um quadro');
      expect(opacidadeAoSumir, lessThan(0.2));
      expect(sumicos, lessThan(30));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('o grupo não atravessa a tela por cima das bolhas', (
    tester,
  ) async {
    await abrir(tester);
    final c = controle(tester);
    final grupos = find.byType(BolhaDoGrupo);
    var antes = [
      for (final e in grupos.evaluate())
        (e.renderObject! as RenderBox).localToGlobal(Offset.zero),
    ];
    var mudou = false;
    for (var i = 0; i < 120; i++) {
      // Arrasta, e depois espera tudo parar
      final anda = i < 80 ? const Offset(4, 3) : Offset.zero;
      if (i < 80) gesto(c, const Offset(195, 400), 0, anda);
      await tester.pump(quadro);
      final agora = [
        for (final e in grupos.evaluate())
          (e.renderObject! as RenderBox).localToGlobal(Offset.zero),
      ];
      mudou |= agora.length > 1;
      // Cada um fica preso ao mapa, anda pouco ou acabou de aparecer
      for (final p in antes) {
        final perto = agora.where(
          (a) => min((a - p).distance, (a - p - anda).distance) < 12,
        );
        expect(
          perto.isNotEmpty || agora.length != antes.length,
          isTrue,
          reason: 'quadro $i: de $p para $agora',
        );
      }
      antes = agora;
    }
    expect(mudou, isTrue, reason: 'o antigo sai enquanto o novo entra');
    expect(grupos, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('arrastando, a bolha vai junto com o mapa, sem atraso', (
    tester,
  ) async {
    final um = PontoInteresse(
      id: 'bar',
      nome: 'Bar',
      categoria: Categoria.bar,
      local: Coordenada(ondeEstou.lat + 900 / 111195, ondeEstou.lng),
    );
    await abrirApp(tester, movimento: true, lugares: LugaresFalsos([um]));
    await tester.pump(const Duration(seconds: 1));
    final c = controle(tester);
    for (var i = 0; i < 8; i++) {
      final antes = ver(tester)['bar']!.centro;
      final centro = c.camera.projectAtZoom(c.camera.center);
      c.move(
        c.camera.unprojectAtZoom(centro - const Offset(0, 10)),
        c.camera.zoom,
      );
      await tester.pump(quadro);
      final andou = ver(tester)['bar']!.centro - antes;
      expect(andou.dy, closeTo(10, 1.5));
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('depois do zoom, cada uma para no lugar certo', (tester) async {
    Future<Map<String, _Vista>> depoisDoZoom({required bool movimento}) async {
      await abrir(tester, movimento: movimento);
      final c = controle(tester);
      c.move(c.camera.center, 13);
      await tester.pump();
      if (movimento) await tester.pump(const Duration(milliseconds: 16));
      for (var i = 0; movimento && i < 60; i++) {
        await tester.pump(quadro);
      }
      final visto = ver(tester);
      await tester.pumpWidget(const SizedBox());
      return visto;
    }

    final parado = await depoisDoZoom(movimento: false);
    final movido = await depoisDoZoom(movimento: true);
    expect(movido.keys.toSet(), parado.keys.toSet());
    for (final id in parado.keys) {
      expect(
        (movido[id]!.centro - parado[id]!.centro).distance,
        lessThanOrEqualTo(Flutuacao.alcance + 0.5),
        reason: id,
      );
    }
  });
}
