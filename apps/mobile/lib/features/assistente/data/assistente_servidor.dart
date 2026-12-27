import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/pedido_http.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../domain/assistente.dart';
import '../domain/regras_locais.dart';

/// Pergunta ao servidor do Kairos. Se ele estiver sem chave de IA, responde
/// com as regras locais.
final class AssistenteServidor implements Assistente {
  const AssistenteServidor(this._cliente, this._api);

  final http.Client _cliente;
  final Uri _api;

  /// O servidor desiste antes, em 25 s, e diz por quê.
  static const _espera = Duration(seconds: 35);
  static const _maximoDeIds = 200;

  @override
  Future<Result<Resposta>> responder(String mensagem, Contexto c) async {
    final maisPerto = c.lugares
        .sortedBy<num>((l) => c.centro.distanciaAte(l.local))
        .take(_maximoDeIds);
    try {
      final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
      final r = await pedirComPrazo(
        _cliente,
        'POST',
        _api.replace(path: '${base}v1/assistente'),
        prazo: _espera,
        json: {
          'mensagem': mensagem,
          'lat': c.centro.lat,
          'lng': c.centro.lng,
          'hora': horaComFuso(c.agora),
          'ids': [for (final l in maisPerto) l.id],
        },
      );
      if (r.statusCode != 200) return Erro(falhaDoStatus(r.statusCode));
      return Ok(_ler(jsonDecode(utf8.decode(r.bodyBytes)), mensagem, c));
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

  static Resposta _ler(Object? json, String mensagem, Contexto c) {
    switch (json) {
      case {'modo': 'basico'}:
        return RegrasLocais.sugerir(mensagem, c);
      case {
        'modo': 'ia',
        'texto': final String texto,
        'sugestoes': final List<Object?> sugestoes,
      }:
        final noMapa = <String, PontoInteresse>{
          for (final l in c.lugares) l.id: l,
        };
        return Resposta(
          texto: texto,
          basica: false,
          sugestoes: [
            for (final s in sugestoes)
              if (s case {'id': final String id, 'motivo': final String motivo})
                if (noMapa[id] case final lugar?) Sugestao(lugar, motivo),
          ],
        );
      default:
        throw const FormatException('assistente');
    }
  }
}

FalhaAssistente falhaDoStatus(int status) => FalhaAssistente(
  status == 429
      ? tr(
          'Too many questions in a row. Wait a moment.',
          'Muitas perguntas seguidas. Espere um pouco.',
        )
      : tr(
          "The assistant couldn't answer right now.",
          'O assistente não conseguiu responder agora.',
        ),
);

/// "2026-12-27T20:30:00-03:00", na hora do aparelho.
String horaComFuso(DateTime hora) {
  final local = hora.toLocal();
  final fuso = local.timeZoneOffset;
  String dois(int n) => '$n'.padLeft(2, '0');
  final minutos = fuso.inMinutes.abs();
  return '${local.toIso8601String().substring(0, 19)}'
      '${fuso.isNegative ? '-' : '+'}'
      '${dois(minutos ~/ 60)}:${dois(minutos % 60)}';
}
