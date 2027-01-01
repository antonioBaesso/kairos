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
  const SemConta({this.expirou = false});

  /// A pessoa não pediu para sair: a sessão deixou de valer.
  final bool expirou;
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
  bool _expirou = false;

  @override
  EstadoConta build() {
    final autenticacao = ref.watch(autenticacaoProvider);
    if (!autenticacao.disponivel) return const ContaIndisponivel();
    final ouvinte = autenticacao.sessao.listen((conta) {
      state = _com(conta);
      if (!_lida.isCompleted) _lida.complete();
    });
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
        if (_acabou(falha)) await expirou();
        return falha;
    }
  }

  EstadoConta _com(Conta? conta) {
    if (conta == null) return SemConta(expirou: _expirou);
    _expirou = false;
    return ComConta(conta);
  }

  /// Nulo se saiu. O que é do aparelho continua nele.
  Future<Falha?> sair() async {
    switch (await ref.read(autenticacaoProvider).sair()) {
      case Ok():
        if (ref.mounted) state = _com(null);
        return null;
      case Erro(:final falha):
        return falha;
    }
  }

  /// A sessão não vale mais em lugar nenhum: sai, e a tela Conta diz por quê.
  Future<void> expirou() async {
    if (!ref.mounted || state is SemConta) return;
    _expirou = true;
    await sair();
  }

  /// A prova de quem é a pessoa, para o servidor. Nula para quem não entrou.
  Future<Result<String>?> token({bool novo = false}) async {
    if (!await _sessaoLida()) {
      return const Erro(FalhaConta(MotivoSemConta.foraDoAr));
    }
    if (state is! ComConta) return null;
    final r = await ref.read(autenticacaoProvider).token(novo: novo);
    if (r case Erro(:final falha) when _acabou(falha)) await expirou();
    return r;
  }

  static bool _acabou(Falha falha) =>
      falha == const FalhaConta(MotivoSemConta.sessaoExpirada);

  Future<bool> _sessaoLida() async {
    if (state is! ContaCarregando) return true;
    try {
      await _lida.future.timeout(const Duration(seconds: 5));
      return ref.mounted;
    } on TimeoutException {
      return false;
    }
  }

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

  /// Sem saber quem está na conta, o servidor decide.
  Future<bool> _esperarEConferir() async =>
      await _sessaoLida() && _faltaConfirmar && await _conferirSeFalta();
}
