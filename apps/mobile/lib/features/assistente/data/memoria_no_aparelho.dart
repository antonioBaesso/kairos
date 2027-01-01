import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/plano.dart';
import '../domain/tema.dart';

final class MemoriaNoAparelho implements RepositorioMemoria {
  const MemoriaNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _gostos = 'memoria_gostos';
  static const _transporte = 'memoria_transporte';
  static const _porCidade = 'memoria_transporte_por_cidade';

  /// Um texto por cidade: "Curitiba=carro".
  static const _transportes = 'memoria_transportes';

  /// Um texto por tema: "teatro=4".
  static const _escolhas = 'memoria_escolhas';
  static const _sugeridos = 'memoria_sugeridos';

  @override
  Future<Memoria> ler() async {
    try {
      return Memoria(
        gostos: await _preferencias.getStringList(_gostos) ?? const [],
        transporte: Transporte.ler(await _preferencias.getString(_transporte)),
        transportePorCidade: await _preferencias.getBool(_porCidade) ?? true,
        transportes: {
          for (final e
              in await _preferencias.getStringList(_transportes) ?? const [])
            // O nome também pode ter "="
            if (e.lastIndexOf('=') case final fim when fim > 0)
              e.substring(0, fim): ?Transporte.ler(e.substring(fim + 1)),
        },
        escolhas: {
          for (final e
              in await _preferencias.getStringList(_escolhas) ?? const [])
            if (e.split('=') case [final codigo, final pontos])
              if ((Tema.ler(codigo), int.tryParse(pontos))
                  case (final tema?, final n?) when n > 0)
                tema: n,
        },
        sugeridos: await _preferencias.getStringList(_sugeridos) ?? const [],
      );
    } on PlatformException {
      return const Memoria();
    }
  }

  @override
  Future<Result<void>> gravar(Memoria memoria) async {
    try {
      await _gravarLista(_gostos, memoria.gostos);
      await _gravarLista(_escolhas, [
        for (final MapEntry(key: tema, value: pontos)
            in memoria.escolhas.entries)
          '${tema.codigo}=$pontos',
      ]);
      await _gravarLista(_sugeridos, memoria.sugeridos);
      await _gravarLista(_transportes, [
        for (final MapEntry(key: cidade, value: t)
            in memoria.transportes.entries)
          '$cidade=${t.codigo}',
      ]);
      if (memoria.transportePorCidade) {
        await _preferencias.remove(_porCidade);
      } else {
        await _preferencias.setBool(_porCidade, false);
      }
      if (memoria.transporte case final t?) {
        await _preferencias.setString(_transporte, t.codigo);
      } else {
        await _preferencias.remove(_transporte);
      }
      return const Ok(null);
    } on PlatformException {
      return Erro(FalhaMemoria());
    }
  }

  /// Vazia, não deixa nem o registro.
  Future<void> _gravarLista(String chave, List<String> lista) => lista.isEmpty
      ? _preferencias.remove(chave)
      : _preferencias.setStringList(chave, lista);
}
