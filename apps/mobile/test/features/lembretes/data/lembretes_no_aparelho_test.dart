import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/lembretes/data/lembretes_no_aparelho.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final class _Quebradas extends InMemorySharedPreferencesAsync {
  _Quebradas() : super.empty();

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'disco');

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'disco');
}

void main() {
  test('começam ligados, e a escolha continua ao reabrir', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    expect(await LembretesNoAparelho(SharedPreferencesAsync()).ligados(), true);
    await LembretesNoAparelho(SharedPreferencesAsync()).gravar(ligados: false);
    expect(
      await LembretesNoAparelho(SharedPreferencesAsync()).ligados(),
      false,
    );
  });

  test('sem conseguir gravar, diz que não gravou', () async {
    SharedPreferencesAsyncPlatform.instance = _Quebradas();
    final lembretes = LembretesNoAparelho(SharedPreferencesAsync());
    expect(await lembretes.gravar(ligados: false), isA<Erro<void>>());
    expect(await lembretes.ligados(), isTrue);
  });
}
