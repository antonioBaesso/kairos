import 'dart:async';

import 'package:riverpod/riverpod.dart';

import 'visibilidade.dart';

/// Fonte da hora atual. Entra por injeção para que os testes controlem o tempo.
abstract interface class Relogio {
  DateTime agora();
}

final class RelogioSistema implements Relogio {
  const RelogioSistema();

  @override
  DateTime agora() => DateTime.now();
}

final relogioProvider = Provider<Relogio>((ref) => const RelogioSistema());

/// A hora atual para mostrar na tela: muda a cada minuto, com o app visível.
final agoraProvider = NotifierProvider<Agora, DateTime>(Agora.new);

final class Agora extends Notifier<DateTime> {
  @override
  DateTime build() {
    final relogio = ref.watch(relogioProvider);
    Timer? virada;
    ref.onDispose(() => virada?.cancel());
    void esperarVirada() {
      final h = relogio.agora();
      final passou = Duration(
        seconds: h.second,
        milliseconds: h.millisecond,
        microseconds: h.microsecond,
      );
      virada = Timer(const Duration(minutes: 1) - passou, () {
        state = relogio.agora();
        esperarVirada();
      });
    }

    if (ref.watch(appVisivelProvider)) esperarVirada();
    return relogio.agora();
  }
}
