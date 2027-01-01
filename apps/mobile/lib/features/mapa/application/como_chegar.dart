import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/ponto_interesse.dart';
import '../domain/rotas_externas.dart';
import 'escolhas.dart';

final appDeMapasProvider = Provider<AppDeMapas>(
  (ref) => throw StateError('appDeMapasProvider precisa ser injetado'),
);

/// Guarda a falha da última tentativa de abrir o app de mapas.
final comoChegarProvider = NotifierProvider.autoDispose<ComoChegar, Falha?>(
  ComoChegar.new,
);

final class ComoChegar extends Notifier<Falha?> {
  bool _abrindo = false;

  @override
  Falha? build() {
    _abrindo = false;
    return null;
  }

  /// Com [aprende] falso, ir até lá não conta como escolha da pessoa.
  Future<void> abrir(PontoInteresse lugar, {bool aprende = true}) async {
    // Um toque repetido não abre o mapa duas vezes
    if (_abrindo) return;
    _abrindo = true;
    state = null;
    final r = await ref.read(appDeMapasProvider).comoChegar(lugar);
    if (!ref.mounted) return;
    _abrindo = false;
    if (aprende && r is Ok) ref.read(aoEscolherProvider)(lugar, Escolha.foiAte);
    state = switch (r) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
  }
}
