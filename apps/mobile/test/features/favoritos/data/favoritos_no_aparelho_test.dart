import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/favoritos/data/favoritos_no_aparelho.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';

final class _Quebradas extends InMemorySharedPreferencesAsync {
  _Quebradas() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'disco');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'disco');
}

void main() {
  void usar(SharedPreferencesAsyncPlatform p) =>
      SharedPreferencesAsyncPlatform.instance = p;
  FavoritosNoAparelho abrir() => FavoritosNoAparelho(SharedPreferencesAsync());

  test('ao reabrir o app, os favoritos continuam lá, inteiros', () async {
    usar(InMemorySharedPreferencesAsync.empty());
    expect((await abrir().ler() as Ok<List<Favorito>>).valor, isEmpty);
    final favoritos = [
      enseadaFavorita,
      clubeAdulto,
      Favorito(
        PontoInteresse(
          id: 'osm-w1',
          nome: 'Parque "1" 🌳',
          categoria: Categoria.turismo,
          local: ondeEstou,
          foto: Uri.parse('https://exemplo.com/f.jpg'),
          creditoFoto: CreditoFoto(
            autor: 'Ana',
            licenca: 'CC BY 4.0',
            pagina: Uri.parse('https://exemplo.com/f'),
          ),
        ),
        ficticio: false,
      ),
    ];
    expect(await abrir().gravar(favoritos), isA<Ok<void>>());
    expect((await abrir().ler() as Ok<List<Favorito>>).valor, favoritos);
  });

  test('conteúdo estragado vira falha, não favoritos pela metade', () async {
    final bom = {
      'fonte': 'osm',
      'id': 'osm-1',
      'nome': 'x',
      'categoria': 'bar',
      'lat': 1,
      'lng': 1,
      'endereco': null,
      'foto': null,
      'adulto': false,
    };
    usar(
      InMemorySharedPreferencesAsync.withData({
        'favoritos': jsonEncode([bom]),
      }),
    );
    expect(await abrir().ler(), isA<Ok<List<Favorito>>>());
    for (final texto in [
      '{',
      '{}',
      '[1]',
      jsonEncode([
        {...bom, 'categoria': 'padaria'},
      ]),
      jsonEncode([
        {...bom, 'lat': 91},
      ]),
      // Sem saber se é adulto, não pode aparecer
      jsonEncode([
        {...bom}..remove('adulto'),
      ]),
    ]) {
      usar(InMemorySharedPreferencesAsync.withData({'favoritos': texto}));
      expect(await abrir().ler(), isA<Erro<List<Favorito>>>(), reason: texto);
    }
  });

  test('sem acesso ao aparelho, ler e gravar falham com mensagem', () async {
    usar(_Quebradas());
    expect(await abrir().ler(), isA<Erro<List<Favorito>>>());
    final gravou = await abrir().gravar(const []);
    expect((gravou as Erro<void>).falha.mensagem, contains('guardar'));
  });
}
