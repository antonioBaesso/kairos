import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/data/sse.dart';

void main() {
  Future<List<EventoSse>> ler(String texto, {int pedaco = 1 << 20}) {
    final bytes = utf8.encode(texto);
    return lerSse(
      Stream.fromIterable([
        for (var i = 0; i < bytes.length; i += pedaco)
          bytes.skip(i).take(pedaco).toList(),
      ]),
    ).toList();
  }

  const texto =
      'event: completo\ndata: {"nome":"Pátio"}\n\n'
      ': sem mudanças\n\n'
      'data: um\ndata: dois\nid: 7\n\n';
  const eventos = [
    (nome: 'completo', dados: '{"nome":"Pátio"}'),
    (nome: null, dados: 'sem mudanças'),
    (nome: 'message', dados: 'um\ndois'),
  ];

  test('separa eventos e comentários', () async {
    expect(await ler(texto), eventos);
  });

  test('pedaços cortados em qualquer ponto não mudam nada', () async {
    for (final pedaco in [1, 2, 3, 7]) {
      expect(await ler(texto, pedaco: pedaco), eventos);
    }
    expect(await ler(texto.replaceAll('\n', '\r\n'), pedaco: 5), eventos);
  });

  test('evento incompleto no fim é descartado', () async {
    expect(await ler('event: mudanca\ndata: {"a":'), isEmpty);
  });
}
