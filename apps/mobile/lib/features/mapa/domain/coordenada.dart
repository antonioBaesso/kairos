import 'dart:math';

final class Coordenada {
  const Coordenada(this.lat, this.lng);

  final double lat;
  final double lng;

  static const _raioDaTerra = 6371008.8;

  /// Distância em metros pela fórmula de haversine.
  double distanciaAte(Coordenada outra) {
    final dLat = _rad(outra.lat - lat);
    final dLng = _rad(outra.lng - lng);
    final h =
        pow(sin(dLat / 2), 2) +
        cos(_rad(lat)) * cos(_rad(outra.lat)) * pow(sin(dLng / 2), 2);
    return 2 * _raioDaTerra * asin(min(1, sqrt(h)));
  }

  /// Direção inicial em graus, de 0 a 360, a partir do norte e no sentido
  /// horário.
  double direcaoAte(Coordenada outra) {
    final dLng = _rad(outra.lng - lng);
    final a = _rad(lat), b = _rad(outra.lat);
    final y = sin(dLng) * cos(b);
    final x = cos(a) * sin(b) - sin(a) * cos(b) * cos(dLng);
    return (atan2(y, x) * 180 / pi) % 360;
  }

  static double _rad(double graus) => graus * pi / 180;

  @override
  bool operator ==(Object other) =>
      other is Coordenada && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}
