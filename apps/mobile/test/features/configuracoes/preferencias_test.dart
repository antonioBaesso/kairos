import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/configuracoes/data/preferencias_no_aparelho.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../apoio/falsos.dart';
import '../../apoio/preferencias.dart';

void main() {
  test('o filtro separa o que é proibido do que só não é sugerido', () {
    PontoInteresse lugar({bool adulto = false, bool foto = false}) =>
        PontoInteresse(
          id: 'a',
          nome: 'A',
          categoria: Categoria.bar,
          local: ondeEstou,
          adulto: adulto,
          foto: foto ? Uri.parse('demo:bar') : null,
        );
    const padrao = FiltroLugares();
    expect(padrao.sugere(lugar()), isTrue);
    expect(padrao.permite(lugar(adulto: true, foto: true)), isFalse);
    expect(padrao.sugere(lugar(adulto: true, foto: true)), isFalse);

    const soComFoto = FiltroLugares(semFoto: false);
    expect(soComFoto.permite(lugar()), isTrue);
    expect(soComFoto.sugere(lugar()), isFalse);
    expect(soComFoto.sugere(lugar(foto: true)), isTrue);

    const adultos = FiltroLugares(adultos: true);
    expect(adultos.sugere(lugar(adulto: true)), isTrue);
  });

  test('as escolhas continuam no aparelho', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    PreferenciasNoAparelho aparelho() =>
        PreferenciasNoAparelho(SharedPreferencesAsync());
    expect(await aparelho().ler(), const FiltroLugares());
    const escolhas = FiltroLugares(adultos: true, semFoto: false);
    await aparelho().gravar(escolhas);
    expect(await aparelho().ler(), escolhas);
  });

  group('preferências', () {
    late PreferenciasFalsas aparelho;
    late ProviderContainer container;
    FiltroLugares agora() => container.read(preferenciasProvider);
    Preferencias preferencias() =>
        container.read(preferenciasProvider.notifier);
    setUp(() {
      aparelho = PreferenciasFalsas(const FiltroLugares(adultos: true));
      container = ProviderContainer.test(
        overrides: [
          repositorioPreferenciasProvider.overrideWithValue(aparelho),
        ],
      )..listen(preferenciasProvider, (_, _) {});
    });

    test('esconde lugares adultos até ler o que está guardado', () async {
      expect(agora().adultos, isFalse);
      await pumpEventQueue();
      expect(agora().adultos, isTrue);
    });

    test('mudar uma escolha durante a leitura mantém a outra', () async {
      final espera = aparelho.espera = Completer<void>();
      final mudanca = preferencias().mudar(semFoto: false);
      await pumpEventQueue();
      espera.complete();
      await mudanca;
      const juntas = FiltroLugares(adultos: true, semFoto: false);
      expect(agora(), juntas);
      expect(aparelho.guardadas, juntas);
    });

    test('se não der para guardar, volta ao que era', () async {
      await pumpEventQueue();
      aparelho.falhar = true;
      expect(await preferencias().mudar(adultos: false), isA<Erro<void>>());
      expect(agora().adultos, isTrue);
    });
  });
}
