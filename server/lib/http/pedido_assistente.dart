import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../core/result.dart';
import '../domain/assistente.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import 'consulta_pontos.dart';

/// Corpo de `POST /v1/assistente`, já validado.
final class PedidoAssistente {
  const PedidoAssistente._({
    required this.mensagem,
    required this.area,
    required this.momento,
    required this.ids,
  });

  final String mensagem;
  final Area area;
  final Momento momento;
  final Set<String> ids;

  static const tamanhoDaMensagem = 500;
  static const quantidadeDeIds = 100;
  static const _bytes = 32 * 1024;

  static Future<Result<PedidoAssistente>> ler(Request pedido) async {
    final corpo = <int>[];
    await for (final parte in pedido.read()) {
      corpo.addAll(parte);
      if (corpo.length > _bytes) return _invalido('corpo grande demais');
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(corpo));
    } on FormatException {
      return _invalido('o corpo deve ser um JSON');
    }
    if (json is! Map<String, Object?>) {
      return _invalido('o corpo deve ser um objeto JSON');
    }
    return _validar(json);
  }

  static Result<PedidoAssistente> _validar(Map<String, Object?> json) {
    final mensagem = json['mensagem'];
    if (mensagem is! String ||
        mensagem.trim().isEmpty ||
        mensagem.length > tamanhoDaMensagem) {
      return _invalido(
        'mensagem deve ser um texto de 1 a $tamanhoDaMensagem caracteres',
      );
    }
    final lat = _grau(json['lat'], 90);
    if (lat == null) return _invalido('lat deve ser um número de -90 a 90');
    final lng = _grau(json['lng'], 180);
    if (lng == null) return _invalido('lng deve ser um número de -180 a 180');
    final momento = _momento(json['hora']);
    if (momento == null) {
      return _invalido('hora deve ser como 2026-12-27T20:30:00-03:00');
    }
    final ids = json['ids'];
    if (ids is! List ||
        ids.length > quantidadeDeIds ||
        ids.any((id) => id is! String)) {
      return _invalido('ids deve ser uma lista de até $quantidadeDeIds textos');
    }
    return Ok(
      PedidoAssistente._(
        mensagem: mensagem.trim(),
        area: Area(
          centro: Coordenada(lat, lng),
          raioMetros: ConsultaPontos.raioPadrao,
        ),
        momento: momento,
        ids: ids.cast<String>().toSet(),
      ),
    );
  }

  static Erro<PedidoAssistente> _invalido(String mensagem) =>
      Erro(PedidoInvalido(mensagem));

  static double? _grau(Object? v, int limite) =>
      v is num && v.isFinite && v.abs() <= limite ? v.toDouble() : null;

  static final _comFuso = RegExp(
    r'^\d{4}-\d\d-\d\dT\d\d:\d\d(?::\d\d(?:\.\d+)?)?(?:Z|([+-])(\d\d):(\d\d))$',
  );

  static Momento? _momento(Object? texto) {
    if (texto is! String) return null;
    final partes = _comFuso.firstMatch(texto);
    final instante = DateTime.tryParse(texto);
    if (partes == null || instante == null) return null;
    final sinal = partes[1] == '-' ? -1 : 1;
    final fuso = partes[1] == null
        ? 0
        : sinal * (int.parse(partes[2]!) * 60 + int.parse(partes[3]!));
    return fuso.abs() > 14 * 60 ? null : Momento(instante.toUtc(), fuso);
  }
}
