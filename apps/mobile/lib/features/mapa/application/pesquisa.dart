import 'dart:async';

import 'package:collection/collection.dart';
import 'package:kairos/core/relogio.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/consulta_lugares.dart';
import '../domain/destaque.dart';
import '../domain/ponto_interesse.dart';
import 'local_atual.dart';
import 'lugares_no_mapa.dart';

/// A busca em uso. Nula sem busca.
final pesquisaProvider = NotifierProvider<Pesquisa, ConsultaLugares?>(
  Pesquisa.new,
);

/// Lugares que combinam com a busca, do mais perto ao mais longe. Nulo sem
/// busca. Recalculado quando a busca, os lugares ou a hora mudam, e por isso
/// nunca mostra o resultado de uma busca anterior.
final encontradosProvider = Provider<List<PontoInteresse>?>((ref) {
  final consulta = ref.watch(pesquisaProvider);
  if (consulta == null) return null;
  final centro = ref.watch(_centroProvider);
  final lugares = ref.watch(_lugaresProvider);
  if (centro == null) return const [];
  final agora = ref.watch(agoraProvider);
  return lugares
      .where((l) => consulta.aceita(l, agora))
      .sortedBy<num>((l) => centro.distanciaAte(l.local));
});

final destaqueProvider = Provider<Destaque?>((ref) {
  final centro = ref.watch(_centroProvider);
  if (centro == null) return null;
  return destaqueEm(
    ref.watch(_lugaresProvider),
    centro,
    ref.watch(agoraProvider),
  );
});

final _centroProvider = Provider(
  (ref) => switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final centro) => centro,
    _ => null,
  },
);

final _lugaresProvider = Provider<List<PontoInteresse>>(
  (ref) => switch (ref.watch(lugaresNoMapaProvider)) {
    LugaresProntos(:final dados) => dados.lugares,
    _ => const [],
  },
);

final class Pesquisa extends Notifier<ConsultaLugares?> {
  static const _entreTeclas = Duration(milliseconds: 300);

  Timer? _espera;

  @override
  ConsultaLugares? build() {
    ref.onDispose(() => _espera?.cancel());
    return null;
  }

  /// Chamado a cada tecla: só vale quando a pessoa para de digitar.
  void digitar(String texto) {
    _espera?.cancel();
    if (texto.trim().isEmpty) return limpar();
    _espera = Timer(_entreTeclas, () => buscar(texto));
  }

  void buscar(String texto) {
    _espera?.cancel();
    state = ConsultaLugares.ler(texto);
  }

  void limpar() {
    _espera?.cancel();
    state = null;
  }
}
