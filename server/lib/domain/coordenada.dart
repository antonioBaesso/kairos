import 'dart:math';

final class Coordenada {
  const Coordenada(this.lat, this.lng);

  final double lat;
  final double lng;

  static const _raioDaTerra = 6371008.8;

  /// Distância em metros pela fórmula de haversine.
  double distanciaAte(Coordenada outra) {
    double rad(double graus) => graus * pi / 180;
    final dLat = rad(outra.lat - lat);
    final dLng = rad(outra.lng - lng);
    final h =
        pow(sin(dLat / 2), 2) +
        cos(rad(lat)) * cos(rad(outra.lat)) * pow(sin(dLng / 2), 2);
    return 2 * _raioDaTerra * asin(min(1, sqrt(h)));
  }

  @override
  bool operator ==(Object other) =>
      other is Coordenada && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}
