import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/comentario.dart';
import '../domain/repositorio_comentarios.dart';
import 'json_comentarios.dart';

/// Última leitura de cada lugar e o apelido, nas preferências do app.
final class ComentariosNoAparelho implements ComentariosGuardados {
  ComentariosNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  /// Uma gravação por vez: a lista de lugares é lida e reescrita.
  Future<void> _fila = Future.value();

  static const _leituras = 'comentarios_lidos';
  static const _apelido = 'comentarios_apelido';
  static const _depois = 'comentarios_levar_depois';

  /// O que foi lido há mais tempo sai.
  static const _maximoDeLugares = 30;
  static const _maximoPorLugar = 20;

  @override
  Future<PaginaDeComentarios?> ler(String lugar) async {
    await _fila;
    final json = (await _lerTudo())[lugar];
    try {
      if (json case {'lidaEm': final String lidaEm}) {
        return lerPagina(json, DateTime.parse(lidaEm));
      }
    } on FormatException {
      // Como se não houvesse
    }
    return null;
  }

  @override
  Future<void> guardar(String lugar, PaginaDeComentarios pagina) =>
      _fila = _fila.then((_) => _guardar(lugar, pagina));

  Future<void> _guardar(String lugar, PaginaDeComentarios pagina) async {
    final todas = await _lerTudo()
      ..remove(lugar);
    todas[lugar] = {
      'lidaEm': pagina.lidaEm.toUtc().toIso8601String(),
      'total': pagina.total,
      'comentarios': [
        for (final c in pagina.comentarios.take(_maximoPorLugar))
          escreverComentario(c),
      ],
      // Sem conexão não há de onde continuar
      'proximo': null,
      'meu': null,
      'meus': pagina.meus.map(escreverComentario).toList(),
    };
    try {
      await _preferencias.setString(
        _leituras,
        jsonEncode({
          for (final l in todas.keys.skip(
            max(0, todas.length - _maximoDeLugares),
          ))
            l: todas[l],
        }),
      );
    } on PlatformException {
      // Só serve para consultar sem conexão
    }
  }

  @override
  Future<void> esquecer() => _fila = _fila.then((_) async {
    try {
      await _preferencias.clear(allowList: {_leituras, _apelido, _depois});
    } on PlatformException {
      // A próxima leitura com conexão substitui o que ficou
    }
  });

  Future<Map<String, Object?>> _lerTudo() async {
    try {
      final texto = await _preferencias.getString(_leituras);
      if ((texto == null ? null : jsonDecode(texto))
          case final Map<String, Object?> m) {
        return m;
      }
    } on PlatformException {
      // Como se não houvesse
    } on FormatException {
      // Idem
    }
    return {};
  }

  @override
  Future<bool> deixouParaDepois() async {
    try {
      return await _preferencias.getBool(_depois) ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> deixarParaDepois() async {
    try {
      await _preferencias.setBool(_depois, true);
    } on PlatformException {
      // Só se pergunta outra vez
    }
  }

  @override
  Future<String?> apelido() async {
    try {
      return await _preferencias.getString(_apelido);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> guardarApelido(String apelido) async {
    try {
      await _preferencias.setString(_apelido, apelido);
    } on PlatformException {
      // A pessoa escreve de novo na próxima vez
    }
  }
}
