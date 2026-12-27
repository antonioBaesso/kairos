import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../domain/coordenada.dart';
import '../domain/planejador.dart';
import 'pedido_externo.dart';
import 'trajetos_estimados.dart';
import 'trajetos_transitous.dart';

/// De carro, com o trânsito previsto para a hora. Se o TomTom falhar, estima
/// pela distância.
final class TrajetosTomTom implements Trajetos {
  const TrajetosTomTom({
    required http.Client cliente,
    required String chave,
    required this.registrar,
  }) : _cliente = cliente,
       _chave = chave;

  final http.Client _cliente;
  final String _chave;
  final Registrar registrar;

  @override
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  }) async {
    final rota = '${coordenadaAproximada(de)}:${coordenadaAproximada(para)}';
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'GET',
        Uri.https('api.tomtom.com', '/routing/1/calculateRoute/$rota/json', {
          'key': _chave,
          'traffic': 'true',
          'travelMode': 'car',
          saindo ? 'departAt' : 'arriveAt': hora.toUtc().toIso8601String(),
        }),
        prazo: const Duration(seconds: 8),
      );
      if (r.statusCode != 200) {
        registrar('TomTom: status ${r.statusCode}');
      } else if (jsonDecode(utf8.decode(r.bodyBytes)) case {
        'routes': [
          {
            'summary': {
              'departureTime': final String saida,
              'arrivalTime': final String chegada,
            },
          },
          ...,
        ],
      }) {
        return Trajeto(
          modo: Transporte.carro,
          saida: DateTime.parse(saida).toUtc(),
          chegada: DateTime.parse(chegada).toUtc(),
        );
      } else {
        registrar('TomTom: resposta fora do formato');
      }
    } on Exception catch (e) {
      registrar('TomTom: ${motivoDaFalha(e)}');
    }
    return const TrajetosEstimados(Transporte.carro)
        .entre(de, para, hora, saindo: saindo);
  }
}
