import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/lembrete.dart';

final class LembretesNoAparelho implements RepositorioLembretes {
  const LembretesNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _ligados = 'lembretes_dos_roteiros';

  @override
  Future<bool> ligados() async {
    try {
      return await _preferencias.getBool(_ligados) ?? true;
    } on PlatformException {
      return true;
    }
  }

  @override
  Future<Result<void>> gravar({required bool ligados}) async {
    try {
      await _preferencias.setBool(_ligados, ligados);
      return const Ok(null);
    } on PlatformException {
      return Erro(FalhaLembretes());
    }
  }
}
