import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/data/roteiros_no_aparelho.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';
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
  RoteirosNoAparelho abrir() => RoteirosNoAparelho(SharedPreferencesAsync());

  final inicio = emSaoPaulo(2026, 12, 31, 23, 30);
  final bar = lugarAberto('bar', Categoria.bar, adulto: true);

  test('ao reabrir o app, os roteiros continuam lá, inteiros', () async {
    usar(InMemorySharedPreferencesAsync.empty());
    expect((await abrir().ler() as Ok<List<RoteiroAgendado>>).valor, isEmpty);
    final roteiros = [
      () {
        final r = marcado(
          '1',
          inicio,
          [bar, enseada],
          partida: rio,
          retiradas: 1,
          favoritos: false,
          surpresa: true,
        );
        return r.comEnvio(r.paradas.first);
      }(),
      marcado(
        '2',
        emSaoPaulo(2027, 1, 5, 12),
        [
          const PontoInteresse(
            id: 'osm-1',
            nome: 'Sem horário',
            categoria: Categoria.turismo,
            local: ondeEstou,
            fusoMinutos: -180,
          ),
        ],
        ficticio: false,
        tipos: {Categoria.turismo},
      ),
    ];
    expect(await abrir().gravar(roteiros), isA<Ok<void>>());
    expect((await abrir().ler() as Ok<List<RoteiroAgendado>>).valor, roteiros);
  });

  test('conteúdo estragado vira falha, não roteiros pela metade', () async {
    usar(InMemorySharedPreferencesAsync.empty());
    await abrir().gravar([
      marcado('1', inicio, [bar], partida: rio),
    ]);
    final texto = (await SharedPreferencesAsync().getString('roteiros'))!;
    Map<String, Object?> bom() =>
        (jsonDecode(texto) as List).single as Map<String, Object?>;
    Map<String, Object?> parada(Map<String, Object?> r) =>
        (r['paradas']! as List).first as Map<String, Object?>;
    Map<String, Object?> lugar(Map<String, Object?> r) =>
        parada(r)['lugar']! as Map<String, Object?>;
    final estragos = <void Function(Map<String, Object?>)>[
      (r) => r.remove('inicio'),
      (r) => r['surpresa'] = 'sim',
      (r) => r['inicio'] = 'ontem',
      (r) => r['paradas'] = <Object?>[],
      (r) => r['pedidas'] = <Object?>[],
      (r) => r['pedidas'] = [1],
      (r) => r['favoritos'] = 1,
      (r) => r['enviados'] = 1,
      (r) => r['enviados'] = [1],
      (r) => r['transporte'] = 'foguete',
      (r) => r['tipos'] = ['padaria'],
      (r) => r['partida'] = {'nome': 'x'},
      (r) => parada(r).remove('saida'),
      (r) => lugar(r)['horario'] = {'periodos': <Object?>[]},
      (r) => (lugar(r)['horario']! as Map)['periodos'] = [
        [1, 2],
      ],
      // Sem saber se é adulto, não pode aparecer
      (r) => lugar(r).remove('adulto'),
    ];
    for (final t in [
      '{',
      '{}',
      '[1]',
      for (final estragar in estragos)
        jsonEncode([
          () {
            final r = bom();
            estragar(r);
            return r;
          }(),
        ]),
    ]) {
      usar(InMemorySharedPreferencesAsync.withData({'roteiros': t}));
      expect(
        await abrir().ler(),
        isA<Erro<List<RoteiroAgendado>>>(),
        reason: t,
      );
    }
  });

  test('roteiro guardado antes de existir o envio continua abrindo', () async {
    usar(InMemorySharedPreferencesAsync.empty());
    final antigo = marcado('1', inicio, [bar]);
    await abrir().gravar([antigo]);
    final texto = (await SharedPreferencesAsync().getString('roteiros'))!;
    final json = (jsonDecode(texto) as List).single as Map<String, Object?>
      ..remove('enviados')
      ..remove('favoritos');
    usar(
      InMemorySharedPreferencesAsync.withData({
        'roteiros': jsonEncode([json]),
      }),
    );
    expect((await abrir().ler() as Ok<List<RoteiroAgendado>>).valor, [antigo]);
  });

  test('sem acesso ao aparelho, ler e gravar falham com mensagem', () async {
    usar(_Quebradas());
    expect(await abrir().ler(), isA<Erro<List<RoteiroAgendado>>>());
    final gravou = await abrir().gravar(const []);
    expect((gravou as Erro<void>).falha.mensagem, contains('guardar'));
  });
}
