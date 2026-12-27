import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/repositorio_preferencias.dart';

final class PreferenciasNoAparelho implements RepositorioPreferencias {
  const PreferenciasNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _adultos = 'lugares_adultos';
  static const _semFoto = 'lugares_sem_foto';

  @override
  Future<FiltroLugares> ler() async {
    const padrao = FiltroLugares();
    try {
      return FiltroLugares(
        adultos: await _preferencias.getBool(_adultos) ?? padrao.adultos,
        semFoto: await _preferencias.getBool(_semFoto) ?? padrao.semFoto,
      );
    } on PlatformException {
      return padrao;
    }
  }

  @override
  Future<Result<void>> gravar(FiltroLugares filtro) async {
    try {
      await _preferencias.setBool(_adultos, filtro.adultos);
      await _preferencias.setBool(_semFoto, filtro.semFoto);
      return const Ok(null);
    } on PlatformException {
      return const Erro(FalhaPreferencias());
    }
  }
}
