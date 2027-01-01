import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'idioma.dart';

/// Faz o pedido e espera a resposta inteira. Passado o [prazo], lança
/// [TimeoutException] e fecha a conexão, em vez de deixá-la presa.
Future<http.Response> pedirComPrazo(
  http.Client cliente,
  String metodo,
  Uri endereco, {
  required Duration prazo,
  Object? json,
  Map<String, String> cabecalhos = const {},
}) async {
  final desistir = Completer<void>();
  final pedido =
      http.AbortableRequest(metodo, endereco, abortTrigger: desistir.future)
        ..headers['accept-language'] = idiomaAtual.codigo
        ..headers.addAll(cabecalhos);
  if (json != null) {
    pedido
      ..headers['content-type'] = 'application/json; charset=utf-8'
      ..body = jsonEncode(json);
  }
  try {
    return await cliente
        .send(pedido)
        .then(http.Response.fromStream)
        .timeout(prazo);
  } finally {
    desistir.complete();
  }
}
