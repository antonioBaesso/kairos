import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/viagens/data/viagens_no_aparelho.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/viagens.dart';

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
  ViagensNoAparelho abrir() => ViagensNoAparelho(SharedPreferencesAsync());

  test('ao reabrir o app, as viagens e os lugares continuam lá', () async {
    usar(InMemorySharedPreferencesAsync.empty());
    expect((await abrir().ler() as Ok<List<Viagem>>).valor, isEmpty);
    final viagens = [
      criarViagem('1', nome: 'Verão "2027" 🌞', lugares: [enseadaGuardada]),
      criarViagem('2'),
    ];
    expect(await abrir().gravar(viagens), isA<Ok<void>>());
    expect((await abrir().ler() as Ok<List<Viagem>>).valor, viagens);
  });

  test('conteúdo estragado vira falha, não viagens pela metade', () async {
    for (final texto in [
      '{',
      '{}',
      '[1]',
      '[{"id":"1"}]',
      '[{"id":"1","nome":"x","destino":{"nome":"Rio","regiao":"RJ","lat":1,'
          '"lng":1},"inicio":[2027,1,2],"fim":[2027,1,1],"lugares":[]}]',
    ]) {
      usar(InMemorySharedPreferencesAsync.withData({'viagens': texto}));
      expect(await abrir().ler(), isA<Erro<List<Viagem>>>(), reason: texto);
    }
  });

  test('sem acesso ao aparelho, ler e gravar falham com mensagem', () async {
    usar(_Quebradas());
    expect(await abrir().ler(), isA<Erro<List<Viagem>>>());
    final gravou = await abrir().gravar(const []);
    expect((gravou as Erro<void>).falha.mensagem, contains('guardar'));
  });
}
