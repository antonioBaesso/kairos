import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/coordenada.dart';
import '../../domain/layout_bolhas.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';
import 'bolha_lugar.dart';
import 'flutuacao.dart';

/// Bolhas sobre o mapa. Fica dentro do `FlutterMap` e se recalcula sozinha
/// quando ele se move ou aproxima.
class CamadaBolhas extends StatelessWidget {
  const CamadaBolhas({
    required this.lugares,
    required this.centro,
    required this.agora,
    this.margens = EdgeInsets.zero,
    super.key,
  });

  final List<PontoInteresse> lugares;

  /// De onde as distâncias são medidas.
  final Coordenada centro;
  final DateTime agora;

  /// Partes da tela cobertas por outros elementos.
  final EdgeInsets margens;

  static const _alturaRotulo = 38.0;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final area = margens.deflateRect(Offset.zero & camera.nonRotatedSize);
    if (area.width <= 0 || area.height <= 0) return const SizedBox.shrink();

    // Se a pessoa arrastou o mapa para longe, as bolhas partem do meio da tela
    final noCentro = camera.latLngToScreenOffset(
      LatLng(centro.lat, centro.lng),
    );
    final visivel = area.deflate(Bolha.menorDiametro).contains(noCentro);
    final origem = visivel ? noCentro : area.center;
    final olhando = camera.screenOffsetToLatLng(origem);
    final referencia = visivel
        ? centro
        : Coordenada(olhando.latitude, olhando.longitude);

    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final layout = calcularLayout(
      lugares,
      centro: referencia,
      quadro: QuadroMapa(
        largura: area.width,
        altura: area.height,
        origem: Point(origem.dx - area.left, origem.dy - area.top),
        metrosPorPixel: _metrosPorPixel(camera.zoom, referencia.lat),
        alturaRotulo: _alturaRotulo * escala,
      ),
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
        child: filho,
      );
    }

    return RitmoFlutuacao(
      builder: (ritmo) => Stack(
        children: [
          // As mais próximas por cima
          for (final b in layout.bolhas.reversed)
            posicionar(
              b.lugar.id,
              b.posicao,
              b.diametro,
              Flutuacao(
                ritmo: ritmo,
                semente: b.lugar.id,
                child: _BolhaComRotulo(
                  lugar: b.lugar,
                  metros: centro.distanciaAte(b.lugar.local),
                  diametro: b.diametro,
                  agora: agora,
                ),
              ),
            ),
          if (layout.grupo case final g?)
            posicionar('grupo', g.posicao, Bolha.menorDiametro, _Grupo(g)),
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
    required this.metros,
    required this.diametro,
    required this.agora,
  });

  final PontoInteresse lugar;
  final double metros;
  final double diametro;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Semantics(
      container: true,
      label: lugarFalado(lugar, metros, agora),
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox.square(dimension: diametro, child: BolhaLugar(lugar)),
          Expanded(
            // Encolhe em vez de cortar; o nome inteiro também está no painel
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  const SizedBox(height: 2),
                  _Etiqueta(lugar.nome, fundo: cores.texto, cor: cores.fundo),
                  _Etiqueta(
                    distanciaCurta(metros),
                    fundo: cores.superficie,
                    cor: cores.textoSecundario,
                  ),
                ],
              ),
            ),
          ),
        ],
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
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor),
      ),
    ),
  );
}

class _Grupo extends StatelessWidget {
  const _Grupo(this.grupo);

  final GrupoBolhas grupo;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final n = grupo.lugares.length;
    return Semantics(
      container: true,
      label: n == 1 ? 'Mais 1 lugar' : 'Mais $n lugares',
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.topCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cores.acao,
            border: Border.all(color: cores.pelicula, width: 4),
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
    );
  }
}
