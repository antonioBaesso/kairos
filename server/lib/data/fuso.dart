import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart' as mapa;
import 'package:timezone/data/latest_all.dart' as dados;
import 'package:timezone/timezone.dart' as tz;

import '../domain/coordenada.dart';

/// Diferença para UTC, em minutos, no lugar e no instante dados. Nulo quando
/// o fuso do lugar não é conhecido.
int? fusoEm(Coordenada local, DateTime instante) => _fusos.offset(
  // O pacote confunde Fernando de Noronha com a África
  local.distanciaAte(_noronha) < 200000
      ? 'America/Noronha'
      : mapa.latLngToTimezoneString(local.lat, local.lng),
  instante,
);

const _noronha = Coordenada(-3.8536, -32.4297);

final _fusos = _Fusos();

final class _Fusos {
  _Fusos() {
    dados.initializeTimeZones();
  }

  int? offset(String nome, DateTime instante) => tz
      .timeZoneDatabase
      .locations[nome]
      ?.timeZone(instante.millisecondsSinceEpoch)
      .offset
      .inMinutes;
}
