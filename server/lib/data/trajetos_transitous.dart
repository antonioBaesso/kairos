import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../core/idioma.dart';
import '../core/log.dart';
import '../domain/coordenada.dart';
import '../domain/planejador.dart';
import 'pedido_externo.dart';
import 'texto_externo.dart';

/// Ônibus, metrô e trem pelo Transitous, com os horários das empresas.
final class TrajetosTransitous implements Trajetos {
  const TrajetosTransitous({
    required http.Client cliente,
    required this.registrar,
  }) : _cliente = cliente;

  final http.Client _cliente;
  final Registrar registrar;

  @override
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  }) async {
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'GET',
        Uri.https('api.transitous.org', '/api/v5/plan', {
          'fromPlace': coordenadaAproximada(de),
          'toPlace': coordenadaAproximada(para),
          'time': hora.toUtc().toIso8601String(),
          'arriveBy': '${!saindo}',
        }),
        prazo: const Duration(seconds: 10),
      );
      if (r.statusCode != 200) return _falhou('status ${r.statusCode}');
      final opcoes = switch (jsonDecode(utf8.decode(r.bodyBytes))) {
        {'itineraries': final List<Object?> lista} => [
          for (final i in lista) ?_ler(i),
        ],
        _ => throw const FormatException('transitous'),
      };
      return saindo
          ? opcoes
                .where((t) => !t.saida.isBefore(hora))
                .sortedBy((t) => t.chegada)
                .firstOrNull
          : opcoes
                .where((t) => !t.chegada.isAfter(hora))
                .sortedBy((t) => t.saida)
                .lastOrNull;
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  static Trajeto? _ler(Object? json) {
    if (json case {
      'startTime': final String saida,
      'endTime': final String chegada,
      'legs': final List<Object?> trechos,
    }) {
      return Trajeto(
        modo: Transporte.publico,
        saida: DateTime.parse(saida).toUtc(),
        chegada: DateTime.parse(chegada).toUtc(),
        linhas: [
          for (final t in trechos)
            if (t case {'mode': final String modo} when modo != 'WALK')
              ?_linha(t, modo),
        ],
      );
    }
    return null;
  }

  static String? _linha(Map<Object?, Object?> trecho, String modo) {
    final nome =
        textoExterno(trecho['routeShortName']) ??
        textoExterno(trecho['routeLongName']);
    return modo == 'BUS' && nome != null
        ? '${tr('Bus', 'Ônibus')} $nome'
        : nome;
  }

  Trajeto? _falhou(String motivo) {
    registrar('Transitous: $motivo');
    return null;
  }
}

/// Com cerca de 100 m de precisão: basta para o trajeto e não entrega a porta
/// de casa.
String coordenadaAproximada(Coordenada c) =>
    '${c.lat.toStringAsFixed(3)},${c.lng.toStringAsFixed(3)}';
