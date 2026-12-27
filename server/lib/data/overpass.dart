import 'dart:async';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import 'pedido_externo.dart';

/// Espera entre as tentativas. É trocada nos testes.
typedef Pausa = Future<void> Function(Duration tempo);

typedef _Tentativa = ({String servidor, Duration pausa, Duration prazo});

/// O principal limita pelo endereço de quem pede, que numa hospedagem gratuita
/// é o mesmo de muita gente. O outro aceita qualquer projeto, mas às vezes
/// responde na hora que está ocupado, e insistir resolve.
const _principal = 'overpass-api.de';
const _reserva = 'overpass.private.coffee';

/// Os segundos de espera antes de cada pedido à reserva.
const _insistencias = [0, 1, 2, 2, 3, 3];

final List<_Tentativa> _tentativas = [
  (
    servidor: _principal,
    pausa: Duration.zero,
    prazo: const Duration(seconds: 12),
  ),
  for (final segundos in _insistencias)
    (
      servidor: _reserva,
      pausa: Duration(seconds: segundos),
      prazo: const Duration(seconds: 20),
    ),
];

/// Faz a [consulta] ao OpenStreetMap. Nulo quando nenhum servidor respondeu;
/// os motivos vão para o log.
Future<http.Response?> consultarOverpass(
  http.Client cliente,
  String consulta, {
  required Registrar registrar,
  Pausa pausar = Future<void>.delayed,
}) async {
  var vencidos = 0;
  for (final (:servidor, :pausa, :prazo) in _tentativas) {
    // Quem demora não é como quem recusa na hora: insistir só prolonga
    if (vencidos == 2) break;
    if (pausa > Duration.zero) await pausar(pausa);
    try {
      final r = await pedirForaComPrazo(
        cliente,
        'POST',
        Uri.https(servidor, '/api/interpreter'),
        prazo: prazo,
        formulario: {'data': consulta},
      );
      if (r.statusCode == 200) return r;
      registrar('OpenStreetMap: $servidor status ${r.statusCode}');
    } on Exception catch (e) {
      if (e is TimeoutException) vencidos++;
      registrar('OpenStreetMap: $servidor ${motivoDaFalha(e)}');
    }
  }
  return null;
}
