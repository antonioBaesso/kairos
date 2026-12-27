import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/ponto_interesse.dart';
import '../domain/rotas_externas.dart';

final appDeMapasProvider = Provider<AppDeMapas>(
  (ref) => throw StateError('appDeMapasProvider precisa ser injetado'),
);

/// Guarda a falha da última tentativa de abrir o app de mapas.
final comoChegarProvider = NotifierProvider.autoDispose<ComoChegar, Falha?>(
  ComoChegar.new,
);

final class ComoChegar extends Notifier<Falha?> {
  @override
  Falha? build() => null;

  Future<void> abrir(PontoInteresse lugar) async {
    state = null;
    final r = await ref.read(appDeMapasProvider).comoChegar(lugar);
    if (!ref.mounted) return;
    state = switch (r) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
  }
}
