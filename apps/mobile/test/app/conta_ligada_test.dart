import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/aparelho.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_desligada.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/data/autenticacao_firebase.dart';
import 'package:riverpod/riverpod.dart';

void main() {
  for (final (nome, demo, provedor, tipo) in [
    ('demonstração', true, 'firebase', isA<AutenticacaoFalsa>()),
    ('sem provedor', false, '', isA<AutenticacaoDesligada>()),
    ('com Firebase', false, 'firebase', isA<AutenticacaoFirebase>()),
  ]) {
    test('$nome: o provedor certo, sem ligar o Firebase', () {
      final configuracao = Configuracao.validar(
        demo: demo,
        apiUrl: 'https://api.exemplo.com',
        tileUrl: Configuracao.tileUrlPadrao,
        provedorDaConta: provedor,
        firebase: const ContaNoFirebase(
          projeto: 'kairos-teste',
          chave: 'chave',
          app: '1:456:android:abc',
        ),
      );
      final container = ProviderContainer.test(
        overrides: aparelhoReal((configuracao as Ok<Configuracao>).valor),
      );
      expect(container.read(autenticacaoProvider), tipo);
      expect(Firebase.apps, isEmpty);
    });
  }

  test('só data/ de conta importa o Firebase', () {
    final quem = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            f.readAsStringSync().contains("'package:firebase_"))
          f.parent.path,
    ];
    expect(quem, isNotEmpty);
    expect(quem.toSet(), {'lib/features/conta/data'});
  });
}
