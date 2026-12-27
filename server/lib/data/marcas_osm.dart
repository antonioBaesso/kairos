import '../domain/coordenada.dart';
import 'texto_externo.dart';

/// Posição de um elemento do OpenStreetMap, no centro se ele for uma área.
Coordenada? localOsm(Map<Object?, Object?> elemento) =>
    _local(elemento) ?? _local(elemento['center']);

Coordenada? _local(Object? json) => switch (json) {
  {'lat': final num lat, 'lon': final num lng}
      when lat.abs() <= 90 && lng.abs() <= 180 =>
    Coordenada(lat.toDouble(), lng.toDouble()),
  _ => null,
};

/// "Rua Augusta, 100 · Consolação, São Paulo", com o que houver.
String? enderecoOsm(Map<String, Object?> marcas) {
  String? junta(List<String> chaves) {
    final partes = [for (final c in chaves) ?textoExterno(marcas['addr:$c'])];
    return partes.isEmpty ? null : partes.join(', ');
  }

  final rua = marcas['addr:street'] == null
      ? null
      : junta(['street', 'housenumber']);
  final partes = [
    ?rua,
    ?junta(['suburb', 'city']),
  ];
  return partes.isEmpty ? null : partes.join(' · ');
}
