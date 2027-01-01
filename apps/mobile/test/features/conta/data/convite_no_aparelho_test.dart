import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/conta/data/convite_no_aparelho.dart';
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
  test('a recusa continua depois de fechar o app', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    expect(await ConviteNoAparelho(SharedPreferencesAsync()).recusado(), false);
    await ConviteNoAparelho(SharedPreferencesAsync()).recusar();
    expect(await ConviteNoAparelho(SharedPreferencesAsync()).recusado(), true);
  });

  test('sem conseguir ler, não insiste; sem gravar, não quebra', () async {
    SharedPreferencesAsyncPlatform.instance = _Quebradas();
    final convite = ConviteNoAparelho(SharedPreferencesAsync());
    await expectLater(convite.recusar(), completes);
    expect(await convite.recusado(), isTrue);
  });
}
