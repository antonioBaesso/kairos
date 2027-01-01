import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/features/conta/application/esperas.dart';
import 'package:kairos/features/conta/application/formulario_da_conta.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/contrato_autenticacao.dart';
import '../../../apoio/falsos.dart';

void main() {
  late AutenticacaoFalsa provedor;
  late RelogioParado relogio;
  late ProviderContainer container;
  setUp(() {
    provedor = AutenticacaoFalsa();
    relogio = RelogioParado(noiteDeDomingo);
    container = ProviderContainer.test(
      overrides: [
        autenticacaoProvider.overrideWithValue(provedor),
        relogioProvider.overrideWithValue(relogio),
      ],
    );
  });

  ProviderSubscription<int> falta(EmailDaConta email) =>
      container.listen(faltaParaOutroProvider(email), (_, _) {});

  test('conta os segundos até poder pedir outro, e para no zero', () {
    fakeAsync((tempo) {
      final senhas = falta(EmailDaConta.senha);
      final confirmacoes = falta(EmailDaConta.confirmacao);
      expect(senhas.read(), 0);
      container
          .read(emailsEnviadosProvider.notifier)
          .marcar(EmailDaConta.senha);
      tempo.flushMicrotasks();
      expect(senhas.read(), 60);
      expect(confirmacoes.read(), 0);
      relogio.hora = relogio.hora.add(const Duration(seconds: 21));
      tempo.elapse(const Duration(seconds: 1));
      expect(senhas.read(), 39);
      relogio.hora = relogio.hora.add(const Duration(seconds: 39));
      tempo.elapse(const Duration(seconds: 1));
      expect(senhas.read(), 0);
      expect(tempo.periodicTimerCount, 0);
    });
  });

  test('o relógio do aparelho atrasado não prende a pessoa', () {
    container.read(emailsEnviadosProvider.notifier).marcar(EmailDaConta.senha);
    relogio.hora = relogio.hora.subtract(const Duration(days: 1));
    expect(falta(EmailDaConta.senha).read(), 0);
  });

  test('o cadastro já conta como envio; a falha comum, não', () async {
    provedor.motivo = MotivoSemConta.semConexao;
    final f = formularioDaContaProvider(Formulario.criar);
    container.listen(f, (_, _) {});
    await container.read(f.notifier).criar(email, senha);
    expect(container.read(emailsEnviadosProvider), isEmpty);
    provedor.motivo = MotivoSemConta.muitasTentativas;
    await container.read(f.notifier).recuperarSenha(email);
    expect(container.read(emailsEnviadosProvider).keys, [EmailDaConta.senha]);
    provedor.motivo = null;
    await container.read(f.notifier).criar(email, senha);
    expect(
      container.read(emailsEnviadosProvider).keys,
      contains(EmailDaConta.confirmacao),
    );
  });

  test(
    'ao voltar para o app, confere o e-mail só se falta confirmar',
    () async {
      final conta = container.listen(minhaContaProvider, (_, _) {});
      final visivel = container.read(appVisivelProvider.notifier);
      Future<void> sairEVoltar() async {
        visivel.sumiu();
        await pumpEventQueue();
        visivel.apareceu();
        await pumpEventQueue();
      }

      await sairEVoltar();
      expect(provedor.pedidos, isEmpty);
      await provedor.criar(email, senha);
      provedor.abrirLinkDeVerificacao(email);
      await pumpEventQueue();
      await sairEVoltar();
      expect(provedor.pedidos, ['criar', 'atualizar']);
      expect((conta.read() as ComConta).conta.verificado, isTrue);
      await sairEVoltar();
      expect(provedor.pedidos, hasLength(2));
    },
  );
}
