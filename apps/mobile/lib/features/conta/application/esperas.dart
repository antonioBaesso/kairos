import 'dart:async';

import 'package:kairos/core/relogio.dart';
import 'package:riverpod/riverpod.dart';

enum EmailDaConta { confirmacao, senha }

/// Entre um e-mail e outro do mesmo tipo. A cota é pequena, e é de todos.
const esperaEntreEmails = Duration(seconds: 60);

/// Quando saiu o último de cada tipo. Dura enquanto o app está aberto.
final emailsEnviadosProvider =
    NotifierProvider<EmailsEnviados, Map<EmailDaConta, DateTime>>(
      EmailsEnviados.new,
    );

final class EmailsEnviados extends Notifier<Map<EmailDaConta, DateTime>> {
  @override
  Map<EmailDaConta, DateTime> build() => const {};

  void marcar(EmailDaConta email) =>
      state = {...state, email: ref.read(relogioProvider).agora()};
}

/// Quantos segundos faltam para poder pedir outro; zero se já pode.
final faltaParaOutroProvider = NotifierProvider.autoDispose
    .family<FaltaParaOutro, int, EmailDaConta>(FaltaParaOutro.new);

final class FaltaParaOutro extends Notifier<int> {
  FaltaParaOutro(this.email);

  final EmailDaConta email;

  @override
  int build() {
    final enviado = ref.watch(emailsEnviadosProvider)[email];
    final relogio = ref.watch(relogioProvider);
    int falta() {
      if (enviado == null) return 0;
      final passou = relogio.agora().difference(enviado);
      // Um relógio atrasado no meio do caminho não pode prender a pessoa
      if (passou.isNegative) return 0;
      return ((esperaEntreEmails - passou).inMilliseconds / 1000).ceil().clamp(
        0,
        esperaEntreEmails.inSeconds,
      );
    }

    final agora = falta();
    if (agora > 0) {
      final ritmo = Timer.periodic(const Duration(seconds: 1), (ritmo) {
        state = falta();
        if (state == 0) ritmo.cancel();
      });
      ref.onDispose(ritmo.cancel);
    }
    return agora;
  }
}
