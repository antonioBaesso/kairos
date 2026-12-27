import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/plano.dart';

final class MemoriaNoAparelho implements RepositorioMemoria {
  const MemoriaNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _gostos = 'memoria_gostos';
  static const _transporte = 'memoria_transporte';

  @override
  Future<Memoria> ler() async {
    try {
      return Memoria(
        gostos: await _preferencias.getStringList(_gostos) ?? const [],
        transporte: Transporte.ler(await _preferencias.getString(_transporte)),
      );
    } on PlatformException {
      return const Memoria();
    }
  }

  @override
  Future<Result<void>> gravar(Memoria memoria) async {
    try {
      // Vazia, não deixa nem o registro
      if (memoria.gostos.isEmpty) {
        await _preferencias.remove(_gostos);
      } else {
        await _preferencias.setStringList(_gostos, memoria.gostos);
      }
      if (memoria.transporte case final t?) {
        await _preferencias.setString(_transporte, t.codigo);
      } else {
        await _preferencias.remove(_transporte);
      }
      return const Ok(null);
    } on PlatformException {
      return const Erro(FalhaMemoria());
    }
  }
}
