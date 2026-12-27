import 'dart:async';
import 'dart:convert';
import 'dart:io' show TlsException;

import 'package:http/http.dart' as http;

/// Pedido a uma fonte externa, com identificação própria. Ao vencer o prazo,
/// fecha a conexão e lança [TimeoutException].
Future<http.Response> pedirForaComPrazo(
  http.Client cliente,
  String metodo,
  Uri endereco, {
  required Duration prazo,
  Map<String, String>? formulario,
  Object? json,
  String? autorizacao,
}) async {
  final desistir = Completer<void>();
  final pedido =
      http.AbortableRequest(metodo, endereco, abortTrigger: desistir.future)
        ..headers['user-agent'] = 'KairosApp/1.0'
        ..headers['accept'] = 'application/json';
  if (autorizacao != null) pedido.headers['authorization'] = autorizacao;
  if (formulario != null) pedido.bodyFields = formulario;
  if (json != null) {
    pedido
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(json);
  }
  Future<http.Response> enviar() async =>
      http.Response.fromStream(await cliente.send(pedido));
  try {
    return await enviar().timeout(prazo);
  } finally {
    desistir.complete();
  }
}

/// Para o log. O texto do erro não serve: traz o endereço pedido, que pode
/// conter a chave ou a posição.
String motivoDaFalha(Exception erro) => switch (erro) {
  TimeoutException() => 'demorou demais',
  FormatException() => 'resposta fora do formato',
  TlsException() => 'certificado recusado',
  _ => 'sem conexão',
};
