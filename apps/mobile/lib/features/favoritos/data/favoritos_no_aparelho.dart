import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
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

Map<String, Object?> _escrever(Favorito f) {
  final l = f.ponto;
  return {
    'fonte': f.chave.fonte,
    'id': l.id,
    'nome': l.nome,
    'categoria': l.categoria.name,
    'lat': l.local.lat,
    'lng': l.local.lng,
    'endereco': l.endereco,
    'foto': l.foto?.toString(),
    if (l.creditoFoto case final c?)
      'creditoFoto': {
        'autor': c.autor,
        'licenca': c.licenca,
        'pagina': '${c.pagina}',
      },
    'adulto': l.adulto,
  };
}

/// Sem a marca adulto, o favorito não é aceito: ele poderia aparecer para quem
/// escondeu esses lugares.
Favorito _ler(Object? json) {
  if (json
      case {
        'fonte': final String fonte,
        'id': final String id,
        'nome': final String nome,
        'categoria': final String categoria,
        'lat': final num lat,
        'lng': final num lng,
        'endereco': final String? endereco,
        'foto': final String? foto,
        'adulto': final bool adulto,
      }
      when lat.abs() <= 90 && lng.abs() <= 180) {
    return Favorito.comChave(
      (fonte: fonte, id: id),
      PontoInteresse(
        id: id,
        nome: nome,
        categoria:
            Categoria.values.asNameMap()[categoria] ??
            (throw FormatException('categoria', categoria)),
        local: Coordenada(lat.toDouble(), lng.toDouble()),
        endereco: endereco,
        foto: foto == null ? null : Uri.parse(foto),
        creditoFoto: switch (json['creditoFoto']) {
          {
            'autor': final String? autor,
            'licenca': final String licenca,
            'pagina': final String pagina,
          } =>
            CreditoFoto(
              autor: autor,
              licenca: licenca,
              pagina: Uri.parse(pagina),
            ),
          _ => null,
        },
        adulto: adulto,
      ),
    );
  }
  throw const FormatException('favorito');
}
