import 'package:riverpod/riverpod.dart';

import '../domain/autenticacao.dart';
import '../domain/conta.dart';

/// Ligado em `app/`.
final autenticacaoProvider = Provider<Autenticacao>(
  (ref) => throw StateError('autenticacaoProvider precisa ser injetado'),
);

sealed class EstadoConta {
  const EstadoConta();
}

final class ContaCarregando extends EstadoConta {
  const ContaCarregando();
}

final class ContaIndisponivel extends EstadoConta {
  const ContaIndisponivel();
}

final class SemConta extends EstadoConta {
  const SemConta();
}

final class ComConta extends EstadoConta {
  const ComConta(this.conta);

  final Conta conta;
}

/// Quem está na conta agora.
final minhaContaProvider = NotifierProvider<MinhaConta, EstadoConta>(
  MinhaConta.new,
);

final class MinhaConta extends Notifier<EstadoConta> {
  @override
  EstadoConta build() {
    final autenticacao = ref.watch(autenticacaoProvider);
    if (!autenticacao.disponivel) return const ContaIndisponivel();
    final ouvinte = autenticacao.sessao.listen(
      (conta) => state = conta == null ? const SemConta() : ComConta(conta),
    );
    ref.onDispose(ouvinte.cancel);
    return const ContaCarregando();
  }
}
