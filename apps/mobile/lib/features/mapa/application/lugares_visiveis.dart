import 'package:riverpod/riverpod.dart';

import '../domain/filtro_lugares.dart';
import '../domain/lugares_proximos.dart';
import '../domain/ponto_interesse.dart';
import 'lugares_no_mapa.dart';

/// As escolhas da pessoa. Ligado em `app/`.
final filtroLugaresProvider = Provider((ref) => const FiltroLugares());

/// O que a pesquisa encontra. Nulo sem lugares carregados.
final lugaresPermitidosProvider = Provider<LugaresProximos?>(
  (ref) => _filtrar(ref, ref.watch(filtroLugaresProvider).permite),
);

/// O que o mapa e o assistente oferecem. Nulo sem lugares carregados.
final lugaresSugeridosProvider = Provider<LugaresProximos?>(
  (ref) => _filtrar(ref, ref.watch(filtroLugaresProvider).sugere),
);

LugaresProximos? _filtrar(Ref ref, bool Function(PontoInteresse) aceita) =>
    switch (ref.watch(lugaresNoMapaProvider)) {
      LugaresProntos(:final dados) => dados.somente(aceita),
      _ => null,
    };
