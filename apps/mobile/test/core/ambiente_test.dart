import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<String> _ler(Map<String, String> valores) async {
  final flutter = Platform.environment['FLUTTER_ROOT'];
  expect(flutter, isNotNull, reason: 'o flutter test informa FLUTTER_ROOT');
  final r = await Process.run('$flutter/bin/cache/dart-sdk/bin/dart', [
    'run',
    for (final MapEntry(:key, :value) in valores.entries)
      '--define=$key=$value',
    'test/apoio/ler_ambiente.dart',
  ]);
  expect(r.exitCode, 0, reason: '${r.stderr}');
  return r.stdout as String;
}

void main() {
  test('lê DEMO, API_URL e TILE_URL definidos na compilação', () async {
    const mapa = 'https://mapa.exemplo.com/{z}/{x}/{y}.png';

    final lido = await _ler({
      'DEMO': 'false',
      'API_URL': 'https://api.exemplo.com',
      'TILE_URL': mapa,
    });

    expect(lido.split('\n'), ['false', 'https://api.exemplo.com', mapa]);
  });

  test('DEMO que não é true nem false é recusado', () async {
    for (final valor in ['False', '0', '']) {
      final lido = await _ler({
        'DEMO': valor,
        'API_URL': 'https://api.exemplo.com',
      });

      expect(lido, startsWith('falha: DEMO'), reason: 'DEMO="$valor"');
    }
  });
}
