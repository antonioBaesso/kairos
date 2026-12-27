import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/repositorio_preferencias.dart';

final repositorioPreferenciasProvider = Provider<RepositorioPreferencias>(
  (ref) =>
      throw StateError('repositorioPreferenciasProvider precisa ser injetado'),
);

final preferenciasProvider = NotifierProvider<Preferencias, FiltroLugares>(
  Preferencias.new,
);

/// Começa no padrão, que esconde lugares adultos, até ler o aparelho.
final class Preferencias extends Notifier<FiltroLugares> {
  late Future<void> _leitura;

  @override
  FiltroLugares build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _leitura = Future.microtask(() async {
      final guardadas = await ref.read(repositorioPreferenciasProvider).ler();
      if (ref.mounted) state = guardadas;
    });
    return const FiltroLugares();
  }

  /// Vale na hora. Se não der para guardar, volta ao que era.
  Future<Result<void>> mudar({bool? adultos, bool? semFoto}) async {
    // Senão a outra escolha guardada se perderia
    await _leitura;
    final antes = state;
    final novo = state = FiltroLugares(
      adultos: adultos ?? antes.adultos,
      semFoto: semFoto ?? antes.semFoto,
    );
    final gravou = await ref.read(repositorioPreferenciasProvider).gravar(novo);
    if (gravou is Erro && ref.mounted && state == novo) state = antes;
    return gravou;
  }
}
