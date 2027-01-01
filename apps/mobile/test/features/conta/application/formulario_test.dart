import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/conta/application/formulario_da_conta.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/contrato_autenticacao.dart';

void main() {
  late AutenticacaoFalsa provedor;
  late ProviderContainer container;
  setUp(() {
    provedor = AutenticacaoFalsa();
    container = ProviderContainer.test(
      overrides: [autenticacaoProvider.overrideWithValue(provedor)],
    );
  });

  test('um envio por vez; enviando, e depois o resultado', () async {
    final tela = container.listen(formularioDaContaProvider, (_, _) {});
    final f = container.read(formularioDaContaProvider.notifier);
    provedor.espera = Completer();
    final primeiro = f.criar(email, senha);
    expect(tela.read().enviando, isTrue);
    expect(await f.criar(email, senha), isFalse);
    provedor.espera!.complete();
    expect(await primeiro, isTrue);
    expect(tela.read(), (enviando: false, falha: null));
    expect(provedor.pedidos, ['criar']);
  });

  test('a falha fica à vista até o próximo envio', () async {
    final tela = container.listen(formularioDaContaProvider, (_, _) {});
    final f = container.read(formularioDaContaProvider.notifier);
    expect(await f.entrar(email, senha), isFalse);
    expect(
      tela.read().falha,
      const FalhaConta(MotivoSemConta.credencialInvalida),
    );
    await f.criar(email, senha);
    expect(tela.read().falha, isNull);
  });

  test('tela fechada: a resposta não mexe em nada, e a conta vale', () async {
    final conta = container.listen(minhaContaProvider, (_, _) {});
    final tela = container.listen(formularioDaContaProvider, (_, _) {});
    provedor.espera = Completer();
    final envio = container
        .read(formularioDaContaProvider.notifier)
        .criar(email, senha);
    tela.close();
    await container.pump();
    provedor.espera!.complete();
    expect(await envio, isFalse);
    await pumpEventQueue();
    expect(conta.read(), isA<ComConta>());
  });

  test('a conta acompanha quem entra e quem sai', () async {
    final estados = <Type>[];
    container.listen(
      minhaContaProvider,
      (_, e) => estados.add(e.runtimeType),
      fireImmediately: true,
    );
    await pumpEventQueue();
    await provedor.criar(email, senha);
    await pumpEventQueue();
    await provedor.sair();
    await pumpEventQueue();
    expect(estados, [ContaCarregando, SemConta, ComConta, SemConta]);
  });
}
