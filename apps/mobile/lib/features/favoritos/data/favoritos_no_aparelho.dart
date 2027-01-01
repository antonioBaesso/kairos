import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/lugar_guardado.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/favorito.dart';

/// Guarda os favoritos nas preferências do app, em JSON.
final class FavoritosNoAparelho implements RepositorioFavoritos {
  const FavoritosNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _chave = 'favoritos';

  @override
  Future<Result<List<Favorito>>> ler() async {
    try {
      final texto = await _preferencias.getString(_chave);
      if (texto == null) return const Ok([]);
      if (jsonDecode(texto) case final List<Object?> favoritos) {
        return Ok(favoritos.map(_ler).toList());
      }
      return Erro(_naoLeu);
    } on PlatformException {
      return Erro(_naoLeu);
    } on FormatException {
      return Erro(_naoLeu);
    }
  }

  @override
  Future<Result<void>> gravar(List<Favorito> favoritos) async {
    try {
      await _preferencias.setString(
        _chave,
        jsonEncode([for (final f in favoritos) _escrever(f)]),
      );
      return const Ok(null);
    } on PlatformException {
      return Erro(
        FalhaFavoritos(
          tr(
            "Couldn't save your favorites on this device. Try again.",
            'Não foi possível guardar os favoritos no aparelho. '
                'Tente de novo.',
          ),
        ),
      );
    }
  }

  static FalhaFavoritos get _naoLeu => FalhaFavoritos(
    tr(
      "Couldn't open the favorites saved on this device.",
      'Não foi possível abrir os favoritos guardados no aparelho.',
    ),
  );
}

Map<String, Object?> _escrever(Favorito f) => {
  'fonte': f.chave.fonte,
  ...escreverLugar(f.ponto),
};

Favorito _ler(Object? json) {
  if (json case {'fonte': final String fonte}) {
    final lugar = lerLugarGuardado(json);
    return Favorito.comChave((fonte: fonte, id: lugar.id), lugar);
  }
  throw const FormatException('favorito');
}
