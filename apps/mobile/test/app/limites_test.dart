import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O que uma função não pode conhecer da outra, conferido pelos imports.
void main() {
  Iterable<String> imports(String pasta, [bool Function(String)? so]) sync* {
    final arquivos = Directory(pasta)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && (so?.call(f.path) ?? true));
    expect(arquivos, isNotEmpty, reason: pasta);
    for (final f in arquivos) {
      for (final linha in f.readAsLinesSync()) {
        if (RegExp('^(import|export) ').hasMatch(linha)) yield linha;
      }
    }
  }

  test('o assistente não conhece os comentários', () {
    final doApp = imports('lib/features/assistente');
    final doServidor = imports(
      '../../server/lib',
      (f) => RegExp('assistente|perguntar|plan|groq|roteiro').hasMatch(f),
    );
    expect(doServidor, isNotEmpty);
    for (final linha in [...doApp, ...doServidor]) {
      expect(linha, isNot(contains('coment')));
    }
  });

  test('voz, widget, favoritos e roteiros não abrem conexão própria', () {
    for (final funcao in ['voz', 'widget_inicial', 'favoritos', 'roteiros']) {
      for (final linha in imports('lib/features/$funcao')) {
        expect(linha, isNot(contains('package:http')), reason: funcao);
        expect(linha, isNot(contains('pedido_http')), reason: funcao);
        expect(linha, isNot(contains('HttpClient')), reason: funcao);
        expect(linha, isNot(contains('_servidor.dart')), reason: funcao);
      }
    }
  });
}
