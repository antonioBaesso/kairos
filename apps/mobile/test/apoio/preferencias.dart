import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/configuracoes/domain/repositorio_preferencias.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';

final class PreferenciasFalsas implements RepositorioPreferencias {
  PreferenciasFalsas([this.guardadas = const FiltroLugares()]);

  FiltroLugares guardadas;
  bool falhar = false;

  /// Quando existe, a leitura só termina depois de completado.
  Completer<void>? espera;

  @override
  Future<FiltroLugares> ler() async {
    final lidas = guardadas;
    await espera?.future;
    return lidas;
  }

  @override
  Future<Result<void>> gravar(FiltroLugares filtro) async {
    if (falhar) return const Erro(FalhaPreferencias());
    guardadas = filtro;
    return const Ok(null);
  }
}
