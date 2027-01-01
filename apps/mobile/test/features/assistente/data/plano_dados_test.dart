import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/data/memoria_no_aparelho.dart';
import 'package:kairos/features/assistente/data/planejador_servidor.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/mapa/data/lugares_dto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/falsos.dart';

/// Os blocos JSON de `docs/API.md`: o contrato que o servidor também segue.
final _exemplos = [
  for (final m in RegExp(
    r'```json\s*(\{.*?\})\s*```',
    dotAll: true,
  ).allMatches(File('../../docs/API.md').readAsStringSync()))
    jsonDecode(m[1]!) as Map<String, Object?>,
];

void main() {
  final pedidoCerto = _exemplos.firstWhere((e) => e.containsKey('gostos'));
  final respostaCerta = _exemplos.firstWhere((e) => e['modo'] == 'roteiro');

  Future<Result<Plano?>> pedir(
    Object corpo, {
    int status = 200,
    void Function(http.Request)? aoPedir,
  }) =>
      PlanejadorServidor(
        MockClient((p) async {
          aoPedir?.call(p);
          return http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);
        }),
        Uri.parse('https://api.exemplo.com'),
        lerLugar,
      ).planejar(
        PedidoDePlano(
          mensagem: 'oi',
          contexto: Contexto(
            centro: ondeEstou,
            agora: noiteDeDomingo,
            lugares: const [],
          ),
          memoria: const Memoria(
            gostos: ['gosta de sushi'],
            transporte: Transporte.publico,
            escolhas: {Tema.teatro: 4, Tema.bar: 1},
          ),
          conversa: const [(daPessoa: true, texto: 'Oi')],
          favoritos: const ['osm-1'],
          usarFavoritos: true,
          favoritosAntes: false,
        ),
      );

  test('segue o contrato na ida e na volta', () async {
    late http.Request pedido;
    final r = await pedir(respostaCerta, aoPedir: (p) => pedido = p);
    final corpo = jsonDecode(pedido.body) as Map<String, Object?>;
    expect(pedido.url.path, '/v1/roteiro');
    expect(corpo.keys, pedidoCerto.keys);
    expect(corpo['transporte'], 'publico');
    expect(corpo['gostos'], ['gosta de sushi', 'costuma escolher: teatro']);
    expect((corpo['conversa']! as List).single, {
      'de': 'pessoa',
      'texto': 'Oi',
    });

    expect(corpo['favoritos'], {
      'ids': ['osm-1'],
      'usar': true,
      'antes': false,
    });

    final parada = (r as Ok<Plano?>).valor!.paradas.single;
    expect(parada.lugar.nome, 'Parque Ibirapuera');
    expect(parada.trajeto.linhas, ['Ônibus 6358-10']);
    expect(parada.chegada, DateTime.utc(2026, 12, 27, 18));
  });

  test('modo básico é nulo; resposta estranha é falha', () async {
    expect((await pedir({'modo': 'basico'}) as Ok<Plano?>).valor, isNull);
    for (final ruim in [
      {'modo': 'roteiro'},
      {
        ...respostaCerta,
        'paradas': [{}],
      },
      {...respostaCerta, 'volta': 'a pé'},
    ]) {
      expect(await pedir(ruim), isA<Erro<Plano?>>(), reason: '$ruim');
    }
    final muitas = await pedir({}, status: 429) as Erro<Plano?>;
    expect(muitas.falha.mensagem, contains('Muitas perguntas'));
  });

  test('a memória fica no aparelho e some inteira quando apagada', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final guardadas = SharedPreferencesAsync();
    final aparelho = MemoriaNoAparelho(guardadas);
    expect((await aparelho.ler()).vazia, isTrue);
    await aparelho.gravar(
      const Memoria(
        gostos: ['curte trilha'],
        transporte: Transporte.aPe,
        transportePorCidade: false,
        transportes: {'Curitiba': Transporte.carro},
        escolhas: {Tema.japonesa: 4},
        sugeridos: ['a', 'b'],
      ),
    );
    final lida = await aparelho.ler();
    expect(lida.gostos, ['curte trilha']);
    expect(lida.transporte, Transporte.aPe);
    expect(lida.transportePorCidade, isFalse);
    expect(lida.transportes, {'Curitiba': Transporte.carro});
    expect(lida.escolhas, {Tema.japonesa: 4});
    expect(lida.sugeridos, ['a', 'b']);
    await aparelho.gravar(const Memoria());
    expect(await guardadas.getKeys(), isEmpty);
  });

  test('a memória não repete nem passa do limite', () {
    final cheia = const Memoria().comGostos([
      for (var i = 0; i < 31; i++) 'gosto $i',
      'gosto 30',
    ]);
    expect(cheia.gostos, hasLength(Memoria.maximoDeGostos));
    expect(cheia.gostos.first, 'gosto 1');
  });
}
