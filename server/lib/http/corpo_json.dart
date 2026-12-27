import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../core/result.dart';
import '../domain/assistente.dart';
import '../domain/coordenada.dart';

const tamanhoDaMensagem = 500;
const _bytes = 32 * 1024;

Erro<T> invalido<T>(String mensagem) => Erro(PedidoInvalido(mensagem));

Future<Result<Map<String, Object?>>> lerCorpo(Request pedido) async {
  final corpo = <int>[];
  await for (final parte in pedido.read()) {
    corpo.addAll(parte);
    if (corpo.length > _bytes) return invalido('corpo grande demais');
  }
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(corpo));
  } on FormatException {
    return invalido('o corpo deve ser um JSON');
  }
  return json is Map<String, Object?>
      ? Ok(json)
      : invalido('o corpo deve ser um objeto JSON');
}

typedef Base = ({String mensagem, Coordenada centro, Momento momento});

/// O que todo pedido ao assistente traz: o quê, onde e quando.
Result<Base> lerBase(Map<String, Object?> json) {
  final mensagem = json['mensagem'];
  if (mensagem is! String ||
      mensagem.trim().isEmpty ||
      mensagem.length > tamanhoDaMensagem) {
    return invalido(
      'mensagem deve ser um texto de 1 a $tamanhoDaMensagem caracteres',
    );
  }
  final lat = _grau(json['lat'], 90);
  if (lat == null) return invalido('lat deve ser um número de -90 a 90');
  final lng = _grau(json['lng'], 180);
  if (lng == null) return invalido('lng deve ser um número de -180 a 180');
  final momento = _momento(json['hora']);
  if (momento == null) {
    return invalido('hora deve ser como 2026-12-27T20:30:00-03:00');
  }
  return Ok((
    mensagem: mensagem.trim(),
    centro: Coordenada(lat, lng),
    momento: momento,
  ));
}

double? _grau(Object? v, int limite) =>
    v is num && v.isFinite && v.abs() <= limite ? v.toDouble() : null;

final _comFuso = RegExp(
  r'^\d{4}-\d\d-\d\dT\d\d:\d\d(?::\d\d(?:\.\d+)?)?(?:Z|([+-])(\d\d):(\d\d))$',
);

Momento? _momento(Object? texto) {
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
