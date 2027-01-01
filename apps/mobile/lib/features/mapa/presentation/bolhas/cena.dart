import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Um lugar na tela para uma bolha ou para o grupo.
final class Vaga {
  const Vaga({
    required this.id,
    required this.centro,
    required this.diametro,
    required this.ordem,
    required this.aspecto,
    required this.construir,
    this.desliza = true,
  });

  final String id;

  /// Centro do disco.
  final Offset centro;
  final double diametro;

  /// Na fila de entrada; as mais próximas da pessoa vêm primeiro.
  final int ordem;

  /// O que muda a aparência. Igual ao de antes, a bolha não é refeita.
  final List<Object?> aspecto;

  /// Recebe a posição na fila só das que estão entrando.
  final Widget Function(int ordem) construir;

  /// Falso para quem muda muito de lugar: some e brota no novo, em vez de
  /// atravessar a tela por cima das outras.
  final bool desliza;
}

/// Uma bolha na tela. Fica presa a um ponto do mapa, e o [desvio] a leva aos
/// poucos do lugar antigo ao novo.
final class NaCena {
  NaCena._(this.vaga, this.ponto, this.ordem, {this.presenca = 1});

  /// Distingue na tela a que sai da que entra com o mesmo id.
  final chave = UniqueKey();

  Vaga vaga;
  LatLng ponto;
  int ordem;
  Widget? _filho;
  Offset desvio = Offset.zero;
  Offset _velocidade = Offset.zero;

  /// 1 inteira, 0 fora da tela.
  double presenca;
  bool saindo = false;

  Offset centroEm(MapCamera camera) =>
      camera.latLngToScreenOffset(ponto) + desvio;

  Widget get filho => _filho ??= vaga.construir(ordem);

  bool get _quieta => desvio == Offset.zero && presenca == (saindo ? 0.0 : 1.0);
}

/// Quem está na tela e o movimento de cada um.
final class Cena {
  /// Quanto maior, mais depressa a bolha chega: 14 dá uns 0,4 s, sem passar do
  /// ponto.
  static const _forca = 14.0;
  static const _segundosParaSair = 0.2;

  /// Em dp. Mais perto do que isto, até quem não desliza só se ajeita.
  static const _perto = 48.0;
  static const _mesmoAspecto = ListEquality<Object?>();

  final _naCena = <String, NaCena>{};

  /// As que saem para entrar em outro ponto.
  final _trocadas = <NaCena>[];

  /// Da que fica embaixo à que fica por cima.
  Iterable<NaCena> get todas => [
    ..._trocadas,
    ..._naCena.values.where((b) => b.saindo),
    ..._naCena.values
        .where((b) => !b.saindo)
        .sorted((a, b) => b.vaga.ordem.compareTo(a.vaga.ordem)),
  ];

  /// Põe cada uma na sua vaga. Com [movimento], quem já estava na tela parte de
  /// onde está, e quem perdeu a vaga sai aos poucos.
  void arrumar(List<Vaga> vagas, MapCamera camera, {required bool movimento}) {
    final ids = {for (final v in vagas) v.id};
    if (movimento) {
      for (final b in _naCena.values) {
        if (!ids.contains(b.vaga.id)) b.saindo = true;
      }
    } else {
      _naCena.removeWhere((id, _) => !ids.contains(id));
      _trocadas.clear();
    }
    var entrando = 0;
    for (final v in vagas.sortedBy<num>((v) => v.ordem)) {
      final ponto = camera.screenOffsetToLatLng(v.centro);
      final b = _naCena[v.id];
      if (b == null) {
        _naCena[v.id] = NaCena._(v, ponto, entrando++);
        continue;
      }
      if (movimento &&
          !v.desliza &&
          (b.centroEm(camera) - v.centro).distance > _perto) {
        _trocadas.add(b..saindo = true);
        _naCena[v.id] = NaCena._(v, ponto, 0, presenca: 0);
        continue;
      }
      if (movimento) {
        b.desvio = b.centroEm(camera) - v.centro;
      } else {
        b
          ..desvio = Offset.zero
          .._velocidade = Offset.zero
          ..presenca = 1;
      }
      if (!_mesmoAspecto.equals(b.vaga.aspecto, v.aspecto)) b._filho = null;
      b
        ..vaga = v
        ..ponto = ponto
        ..saindo = false;
    }
  }

  /// Um passo de [segundos]. Falso quando todas já chegaram.
  bool avancar(double segundos) {
    _naCena.removeWhere((_, b) => b.saindo && b.presenca == 0);
    _trocadas.removeWhere((b) => b.presenca == 0);
    for (final b in [..._trocadas, ..._naCena.values]) {
      final passo = segundos / _segundosParaSair;
      b.presenca = (b.presenca + (b.saindo ? -passo : passo)).clamp(0, 1);
      // Mola no amortecimento crítico, resolvida por fórmula: dá o mesmo
      // caminho em telas de 60 e de 120 quadros
      final c = b._velocidade + b.desvio * _forca;
      final resto = exp(-_forca * segundos);
      b
        ..desvio = (b.desvio + c * segundos) * resto
        .._velocidade = (b._velocidade - c * (_forca * segundos)) * resto;
      if (b.desvio.distance < 0.1 && b._velocidade.distance < 1) {
        b
          ..desvio = Offset.zero
          .._velocidade = Offset.zero;
      }
    }
    return _trocadas.isNotEmpty ||
        _naCena.values.any((b) => b.saindo || !b._quieta);
  }
}
