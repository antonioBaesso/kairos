import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/pedido_http.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../domain/assistente.dart';
import '../domain/favoritos_no_roteiro.dart';
import '../domain/plano.dart';
import 'assistente_servidor.dart';

/// Pede o roteiro ao servidor do Kairos.
final class PlanejadorServidor implements Planejador {
  const PlanejadorServidor(this._cliente, this._api, this._lerLugar);

  final http.Client _cliente;
  final Uri _api;

  /// Lê um lugar no formato de `/v1/pontos`. Lança [FormatException].
  final PontoInteresse Function(Object? json) _lerLugar;

  /// Duas idas ao modelo, a busca de lugares e os trajetos.
  static const _espera = Duration(seconds: 90);

  static const _maximoDeFavoritos = 200;

  @override
  Future<Result<Plano?>> planejar(PedidoDePlano p) async {
    try {
      final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
      final r = await pedirComPrazo(
        _cliente,
        'POST',
        _api.replace(path: '${base}v1/roteiro'),
        prazo: _espera,
        json: {
          'mensagem': p.mensagem,
          'lat': p.contexto.centro.lat,
          'lng': p.contexto.centro.lng,
          'hora': horaComFuso(p.contexto.agora),
          'gostos': p.memoria.paraOAssistente,
          'transporte': p.memoria.transporte?.codigo,
          'conversa': [
            for (final f in p.conversa)
              {'de': f.daPessoa ? 'pessoa' : 'assistente', 'texto': f.texto},
          ],
          'temRoteiro': p.temRoteiro,
          'adultos': p.adultos,
          'favoritos': {
            'ids': p.favoritos.take(_maximoDeFavoritos).toList(),
            'usar': p.usarFavoritos,
            'antes': p.favoritosAntes,
          },
        },
      );
      if (r.statusCode != 200) return Erro(falhaDoStatus(r.statusCode));
      return Ok(_ler(jsonDecode(utf8.decode(r.bodyBytes))));
    } on TimeoutException {
      return Erro(
        FalhaAssistente(
          tr('The answer took too long.', 'A resposta demorou demais.'),
        ),
      );
    } on FormatException {
      return Erro(
        FalhaAssistente(
          tr(
            'The assistant sent an unexpected answer.',
            'O assistente respondeu algo estranho.',
          ),
        ),
      );
    } on Exception {
      return Erro(
        FalhaAssistente(
          tr(
            "Couldn't reach the server. Check your connection.",
            'Sem conexão com o servidor. Confira sua internet.',
          ),
        ),
      );
    }
  }

  Plano? _ler(Object? json) {
    switch (json) {
      case {'modo': 'basico'}:
        return null;
      case {
        'texto': final String texto,
        'opcoes': final List<Object?> opcoes,
        'paradas': final List<Object?> paradas,
        'volta': final Object? volta,
        'aprendido': final List<Object?> aprendido,
      }:
        return Plano(
          texto: texto,
          opcoes: opcoes.whereType<String>().toList(),
          paradas: paradas.map(_parada).toList(),
          volta: volta == null ? null : _trajeto(volta),
          aprendidos: [
            for (final a in aprendido)
              if (a case {
                'texto': final String texto,
                'sensivel': final bool sensivel,
              })
                (texto: texto, sensivel: sensivel),
          ],
          transporte: Transporte.ler(json['transporte']),
          favoritos: SobreFavoritos.values.asNameMap()[json['favoritos']],
        );
      default:
        throw const FormatException('plano');
    }
  }

  ParadaDoPlano _parada(Object? json) {
    if (json case {
      'lugar': final Object? lugar,
      'chegada': final String chegada,
      'saida': final String saida,
      'motivo': final String motivo,
      'trajeto': final Object? trajeto,
    }) {
      return ParadaDoPlano(
        lugar: _lerLugar(lugar),
        chegada: DateTime.parse(chegada).toUtc(),
        saida: DateTime.parse(saida).toUtc(),
        motivo: motivo,
        trajeto: _trajeto(trajeto),
      );
    }
    throw const FormatException('parada');
  }

  static Trajeto _trajeto(Object? json) {
    if (json case {
      'modo': final String modo,
      'saida': final String saida,
      'chegada': final String chegada,
      'linhas': final List<Object?> linhas,
      'estimado': final bool estimado,
    }) {
      return Trajeto(
        modo:
            Transporte.ler(modo) ?? (throw const FormatException('transporte')),
        saida: DateTime.parse(saida).toUtc(),
        chegada: DateTime.parse(chegada).toUtc(),
        linhas: linhas.whereType<String>().toList(),
        estimado: estimado,
      );
    }
    throw const FormatException('trajeto');
  }
}
