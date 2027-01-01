import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/lugar_guardado.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/visita.dart';

/// Guarda o histórico nas preferências do app, em JSON.
final class VisitadosNoAparelho implements RepositorioVisitados {
  const VisitadosNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _chave = 'visitados';

  @override
  Future<Result<List<Visita>>> ler() async {
    try {
      final texto = await _preferencias.getString(_chave);
      if (texto == null) return const Ok([]);
      if (jsonDecode(texto) case final List<Object?> visitas) {
        return Ok(visitas.map(_ler).toList());
      }
      return Erro(_naoLeu);
    } on PlatformException {
      return Erro(_naoLeu);
    } on FormatException {
      return Erro(_naoLeu);
    }
  }

  @override
  Future<Result<void>> gravar(List<Visita> visitas) async {
    try {
      await _preferencias.setString(
        _chave,
        jsonEncode([for (final v in visitas) _escrever(v)]),
      );
      return const Ok(null);
    } on PlatformException {
      return Erro(
        FalhaVisitados(
          tr(
            "Couldn't save your visited places on this device. Try again.",
            'Não foi possível guardar os lugares visitados no aparelho. '
                'Tente de novo.',
          ),
        ),
      );
    }
  }

  static FalhaVisitados get _naoLeu => FalhaVisitados(
    tr(
      "Couldn't open the visited places saved on this device.",
      'Não foi possível abrir os lugares visitados guardados no aparelho.',
    ),
  );
}

Map<String, Object?> _escrever(Visita v) => {
  ...escreverLugar(v.ponto),
  'ficticio': v.ficticio,
  'marcada': v.marcada.toUtc().toIso8601String(),
};

Visita _ler(Object? json) {
  if (json case {
    'ficticio': final bool ficticio,
    'marcada': final String marcada,
  }) {
    return Visita(
      lerLugarGuardado(json),
      ficticio: ficticio,
      marcada: DateTime.parse(marcada),
    );
  }
  throw const FormatException('visita');
}
