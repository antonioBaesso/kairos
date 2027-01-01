import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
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
  /// O provedor já disse se há alguém na conta.
  final _lida = Completer<void>();

  @override
  EstadoConta build() {
    final autenticacao = ref.watch(autenticacaoProvider);
    if (!autenticacao.disponivel) return const ContaIndisponivel();
    final ouvinte = autenticacao.sessao.listen((conta) => state = _com(conta));
    ref.onDispose(ouvinte.cancel);
    // A pessoa pode ter ido ao e-mail abrir o link
    ref.listen(appVisivelProvider, (_, visivel) {
      if (visivel && _faltaConfirmar) conferir();
    });
    return const ContaCarregando();
  }

  bool get _faltaConfirmar => switch (state) {
    ComConta(:final conta) => !conta.verificado,
    _ => false,
  };

  /// Pergunta ao provedor como a conta está. Nulo se ele respondeu.
  Future<Falha?> conferir() async {
    switch (await ref.read(autenticacaoProvider).atualizar()) {
      case Ok(valor: final conta):
        if (ref.mounted) state = _com(conta);
        return null;
      case Erro(:final falha):
        return falha;
    }
  }

  static EstadoConta _com(Conta? conta) =>
      conta == null ? const SemConta() : ComConta(conta);

  /// Se quem entrou ainda não abriu o link do e-mail. Responde na hora para
  /// quem não tem conta ou já confirmou; senão, confere antes de dizer que sim:
  /// o link pode ter sido aberto em outro aparelho.
  FutureOr<bool> faltaConfirmar() => switch (state) {
    ContaCarregando() => _esperarEConferir(),
    _ => _faltaConfirmar ? _conferirSeFalta() : false,
  };

  Future<bool> _conferirSeFalta() async {
    await conferir();
    return ref.mounted && _faltaConfirmar;
  }

  Future<bool> _esperarEConferir() async {
    try {
      await _lida.future.timeout(const Duration(seconds: 5));
      return ref.mounted && _faltaConfirmar && await _conferirSeFalta();
    } on TimeoutException {
      // O servidor decide
      return false;
    }
  }
}
