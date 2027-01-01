import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/contrato_autenticacao.dart';

void main() {
  late AutenticacaoFalsa provedor;
  setUp(() => provedor = AutenticacaoFalsa());

  /// O provedor é quem guarda a sessão: outro container é o app reaberto.
  Future<ProviderContainer> abrir() async {
    final container = ProviderContainer.test(
      overrides: [autenticacaoProvider.overrideWithValue(provedor)],
    );
    container.listen(minhaContaProvider, (_, _) {});
    await pumpEventQueue();
    return container;
  }

  EstadoConta estado(ProviderContainer c) => c.read(minhaContaProvider);
  MinhaConta controle(ProviderContainer c) =>
      c.read(minhaContaProvider.notifier);

  test('reabrir o app mantém a conta, mesmo sem conexão', () async {
    await provedor.criar(email, senha);
    (await abrir()).dispose();
    provedor.motivo = MotivoSemConta.semConexao;
    final c = await abrir();
    expect((estado(c) as ComConta).conta.email, email);
    expect(await controle(c).conferir(), isNotNull);
    expect(await controle(c).token(), isA<Erro>());
    expect(estado(c), isA<ComConta>());
  });

  test('sair não pede senha nem diz que a sessão terminou', () async {
    await provedor.criar(email, senha);
    final c = await abrir();
    expect(await controle(c).sair(), isNull);
    expect((estado(c) as SemConta).expirou, isFalse);
    expect(await controle(c).token(), isNull);
  });

  test('sessão que o provedor não aceita mais: sai e diz por quê', () async {
    await provedor.criar(email, senha);
    final c = await abrir();
    await controle(c).expirou();
    await pumpEventQueue();
    expect((estado(c) as SemConta).expirou, isTrue);
    expect(provedor.pedidos.where((p) => p == 'sair'), hasLength(1));
    await controle(c).expirou();
    expect(provedor.pedidos.where((p) => p == 'sair'), hasLength(1));
    await provedor.entrar(email, senha);
    await pumpEventQueue();
    await controle(c).sair();
    expect((estado(c) as SemConta).expirou, isFalse);
  });

  test('pedir o token logo ao abrir espera a sessão ser lida', () async {
    await provedor.criar(email, senha);
    final c = ProviderContainer.test(
      overrides: [autenticacaoProvider.overrideWithValue(provedor)],
    );
    expect(estado(c), isA<ContaCarregando>());
    expect(await controle(c).token(), isA<Ok<String>>());
  });
}
