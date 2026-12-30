import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/encolhe_ao_tocar.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/coordenada.dart';
import '../../domain/layout_bolhas.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';
import 'bolha_lugar.dart';
import 'crescimento.dart';
import 'flutuacao.dart';

/// Bolhas sobre o mapa. Fica dentro do `FlutterMap` e se recalcula sozinha
/// quando ele se move ou aproxima.
class CamadaBolhas extends StatelessWidget {
  const CamadaBolhas({
    required this.lugares,
    required this.centro,
    required this.agora,
    required this.aoTocar,
    required this.aoTocarGrupo,
    this.doGosto = const {},
    this.margens = EdgeInsets.zero,
    this.botao,
    super.key,
  });

  final List<PontoInteresse> lugares;

  /// Ids dos que combinam com a pessoa e ganham a borda de destaque.
  final Set<String> doGosto;

  /// De onde as distâncias são medidas.
  final Coordenada centro;
  final DateTime agora;

  final ValueChanged<PontoInteresse> aoTocar;
  final ValueChanged<List<PontoInteresse>> aoTocarGrupo;

  /// Partes da tela cobertas por outros elementos.
  final EdgeInsets margens;

  /// Onde está o botão flutuante, que as bolhas não podem cobrir.
  final Rect? botao;

  static const _alturaRotulo = 38.0;
  static const _maiorTexto = 2.0;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final area = margens.deflateRect(Offset.zero & camera.nonRotatedSize);
    if (area.width <= 0 || area.height <= 0) return const SizedBox.shrink();

    final escala = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, _maiorTexto);
    QuadroMapa quadro(Offset origem) => QuadroMapa(
      largura: area.width,
      altura: area.height,
      origem: Point(origem.dx - area.left, origem.dy - area.top),
      metrosPorPixel: _metrosPorPixel(camera.zoom, centro.lat),
      // Duas vizinhas podem flutuar uma na direção da outra
      alturaRotulo: _alturaRotulo * escala + 2 * Flutuacao.alcance,
      obstaculo: switch (botao) {
        null => null,
        final b => (
          centro: Point(b.center.dx - area.left, b.center.dy - area.top),
          raio: b.longestSide / 2 + Flutuacao.alcance,
        ),
      },
    );

    // Se a pessoa arrastou o mapa para longe, as bolhas partem do meio da tela
    var quadroAtual = quadro(
      camera.latLngToScreenOffset(LatLng(centro.lat, centro.lng)),
    );
    Coordenada? partida;
    if (!quadroAtual.comportaOrigem) {
      final meio = camera.screenOffsetToLatLng(area.center);
      partida = Coordenada(meio.latitude, meio.longitude);
      quadroAtual = quadro(area.center);
    }
    final layout = calcularLayout(
      lugares,
      centro: centro,
      agora: agora,
      partida: partida,
      quadro: quadroAtual,
    );

    Widget posicionar(
      String chave,
      Point<double> p,
      double diametro,
      Widget filho,
    ) {
      final largura = diametro + _alturaRotulo * escala;
      return Positioned(
        key: ValueKey(chave),
        left: area.left + p.x - largura / 2,
        top: area.top + p.y - diametro / 2,
        width: largura,
        height: diametro + _alturaRotulo * escala,
        // Acima disso o rótulo cobriria a bolha vizinha
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maiorTexto,
          child: filho,
        ),
      );
    }

    return RitmoFlutuacao(
      builder: (ritmo) => Stack(
        children: [
          // As mais próximas por cima
          for (final (i, b) in layout.bolhas.indexed.toList().reversed)
            posicionar(
              b.lugar.id,
              b.posicao,
              b.diametro,
              Flutuacao(
                ritmo: ritmo,
                semente: b.lugar.id,
                child: Crescimento(
                  diametro: b.diametro,
                  altura: b.diametro + _alturaRotulo * escala,
                  ordem: i,
                  child: _BolhaComRotulo(
                    lugar: b.lugar,
                    doGosto: doGosto.contains(b.lugar.id),
                    metros: b.distancia,
                    diametro: b.diametro,
                    largura: b.diametro + _alturaRotulo * escala,
                    agora: agora,
                    aoTocar: () => aoTocar(b.lugar),
                  ),
                ),
              ),
            ),
          if (layout.grupo case final g?)
            posicionar(
              'grupo',
              g.posicao,
              Bolha.menorDiametro,
              _Grupo(g, aoTocar: () => aoTocarGrupo(g.lugares)),
            ),
        ],
      ),
    );
  }

  static double _metrosPorPixel(double zoom, double lat) =>
      156543.03392 * cos(lat * pi / 180) / pow(2, zoom);
}

class _BolhaComRotulo extends StatelessWidget {
  const _BolhaComRotulo({
    required this.lugar,
    required this.doGosto,
    required this.metros,
    required this.diametro,
    required this.largura,
    required this.agora,
    required this.aoTocar,
  });

  final PontoInteresse lugar;
  final bool doGosto;
  final double metros;
  final double diametro;
  final double largura;
  final DateTime agora;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Semantics(
      container: true,
      button: true,
      onTap: aoTocar,
      label: lugarFalado(lugar, metros, agora, doGosto: doGosto),
      excludeSemantics: true,
      child: EncolheAoTocar(
        aoTocar: aoTocar,
        child: Column(
          children: [
            SizedBox.square(
              dimension: diametro,
              child: BolhaLugar(lugar, destaque: doGosto),
            ),
            const SizedBox(height: Espacos.xxs / 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              // Encolhe até 80% e só então abrevia; o nome inteiro está no
              // painel e no leitor de tela
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: largura / 0.8),
                child: _Etiqueta(
                  lugar.nome,
                  fundo: cores.texto,
                  cor: cores.fundo,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _Etiqueta(
                distanciaCurta(metros),
                fundo: cores.superficie,
                cor: cores.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, {required this.fundo, required this.cor});

  final String texto;
  final Color fundo;
  final Color cor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: fundo, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Espacos.xs, vertical: 1),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor),
      ),
    ),
  );
}

class _Grupo extends StatelessWidget {
  const _Grupo(this.grupo, {required this.aoTocar});

  final GrupoBolhas grupo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final n = grupo.lugares.length;
    return Semantics(
      container: true,
      button: true,
      onTap: aoTocar,
      label:
          '${n == 1 ? tr('1 more place', 'Mais 1 lugar') : tr('$n more places', 'Mais $n lugares')}: '
          '${grupo.lugares.map((l) => l.nome).join(', ')}',
      excludeSemantics: true,
      child: EncolheAoTocar(
        aoTocar: aoTocar,
        child: Align(
          alignment: Alignment.topCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cores.acao,
              border: Border.all(color: cores.pelicula, width: Espacos.xxs),
            ),
            child: SizedBox.square(
              dimension: Bolha.menorDiametro,
              child: Padding(
                padding: const EdgeInsets.all(Espacos.xs),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    grupo.rotulo,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: cores.sobreAcao),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
