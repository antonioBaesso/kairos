import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/lugares_servidor.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/detalhes.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

/// O exemplo de `docs/API.md`: app e servidor seguem o mesmo contrato.
final String _exemplo = RegExp(
  r'```json\s*(\{.*?\})\s*```',
  dotAll: true,
).firstMatch(File('../../docs/API.md').readAsStringSync())![1]!;

typedef _Responder = FutureOr<http.Response> Function(http.Request);

void main() {
  Future<Result<LugaresProximos>> buscar(
    _Responder responder, {
    String api = 'https://api.exemplo.com',
  }) => LugaresServidor(
    MockClient((r) async => responder(r)),
    Uri.parse(api),
  ).buscar(ondeEstou);

  http.Response json(String corpo, [int status = 200]) =>
      http.Response.bytes(utf8.encode(corpo), status);

  Future<String> falha(_Responder responder) async =>
      (await buscar(responder) as Erro<LugaresProximos>).falha.mensagem;

  test('lê os temas; um servidor antigo não os manda', () async {
    Future<List<String>> temas(String corpo) async => (await buscar(
      (_) => json(corpo),
    ) as Ok<LugaresProximos>).valor.lugares.first.temas;
    expect(
      await temas(
        _exemplo.replaceFirst('"temas": []', '"temas": ["teatro", 1]'),
      ),
      ['teatro'],
    );
    expect(await temas(_exemplo.replaceFirst('"temas": [],', '')), isEmpty);
  });

  test('lê o exemplo da documentação', () async {
    final r = await buscar((_) => json(_exemplo));
    final dados = (r as Ok<LugaresProximos>).valor;

    expect(dados.demonstracao, isTrue);
    expect(dados.atualizadoEm, noiteDeDomingo);
    final bar = dados.lugares.single;
    expect(bar.nome, 'Bar do Pátio');
    expect(bar.categoria, Categoria.bar);
    expect(bar.foto, Uri.parse('demo:bar'));
    expect(
      bar.horario!.periodos.single,
      const Periodo(dia: 1, abre: 1020, fecha: 0),
    );
    expect(bar.programacao.single.titulo, 'Jazz no pátio');
  });

  test('campos que a fonte não informou continuam vazios', () async {
    final corpo = jsonDecode(_exemplo) as Map<String, Object?>;
    final lugar = (corpo['pontos']! as List).single as Map<String, Object?>;
    lugar
      ..['endereco'] = null
      ..['foto'] = null
      ..['horario'] = null
      ..['programacao'] = <Object>[];
    final r = await buscar((_) => json(jsonEncode(corpo)));
    final p = (r as Ok<LugaresProximos>).valor.lugares.single;
    expect([p.endereco, p.foto, p.horario], everyElement(isNull));
    expect(p.programacao, isEmpty);
  });

  test('lê o crédito da foto; se vier quebrado, o lugar continua', () async {
    Future<PontoInteresse> com(Object? credito) async {
      final corpo = jsonDecode(_exemplo) as Map<String, Object?>;
      ((corpo['pontos']! as List).single
              as Map<String, Object?>)['creditoFoto'] =
          credito;
      final r = await buscar((_) => json(jsonEncode(corpo)));
      return (r as Ok<LugaresProximos>).valor.lugares.single;
    }

    final lido = await com({
      'autor': 'Ana',
      'licenca': 'CC BY 4.0',
      'pagina': 'https://commons.wikimedia.org/wiki/a',
    });
    expect(
      lido.creditoFoto,
      CreditoFoto(
        autor: 'Ana',
        licenca: 'CC BY 4.0',
        pagina: Uri.parse('https://commons.wikimedia.org/wiki/a'),
      ),
    );
    expect((await com({'autor': 1})).creditoFoto, isNull);
  });

  test('lê o site só se for endereço web', () async {
    for (final (site, lido) in [
      ('https://masp.org.br/', Uri.parse('https://masp.org.br/')),
      ('javascript:alert(1)', null),
      ('tel:190', null),
      (3, null),
    ]) {
      final corpo = jsonDecode(_exemplo) as Map<String, Object?>;
      ((corpo['pontos']! as List).single as Map<String, Object?>)['site'] =
          site;
      final r = await buscar((_) => json(jsonEncode(corpo)));
      final lugar = (r as Ok<LugaresProximos>).valor.lugares.single;
      expect(lugar.site, lido, reason: '$site');
    }
  });

  test('lê os detalhes e larga o que não entende', () async {
    Future<Detalhes> com(Object? detalhes) async {
      final corpo = jsonDecode(_exemplo) as Map<String, Object?>;
      ((corpo['pontos']! as List).single as Map<String, Object?>)['detalhes'] =
          detalhes;
      final r = await buscar((_) => json(jsonEncode(corpo)));
      return (r as Ok<LugaresProximos>).valor.lugares.single.detalhes;
    }

    const pagina = 'https://pt.wikipedia.org/wiki/MASP';
    expect(
      await com({
        'telefone': '+55 11 5555-0100',
        'instagram': 'masp',
        'comodidades': ['wifi', 'novidade', 3, 'gratis'],
        'resumo': {'texto': 'Um museu.', 'pagina': pagina},
      }),
      Detalhes(
        telefone: '+55 11 5555-0100',
        instagram: 'masp',
        comodidades: const [Comodidade.wifi, Comodidade.gratis],
        resumo: (texto: 'Um museu.', pagina: Uri.parse(pagina)),
      ),
    );
    for (final vazio in [
      null,
      'texto',
      {
        'telefone': 'ligue',
        'instagram': '../x',
        'comodidades': 'wifi',
        'resumo': {'texto': 'Sem origem', 'pagina': 'javascript:alert(1)'},
      },
    ]) {
      expect(await com(vazio), const Detalhes(), reason: '$vazio');
    }
  });

  test('a falha também sai em inglês', () async {
    idiomaAtual = Idioma.ingles;
    addTearDown(() => idiomaAtual = Idioma.portugues);
    expect(await falha((_) => json('{}')), contains('unexpected answer'));
  });

  test('coordenada impossível é recusada', () async {
    final corpo = _exemplo.replaceFirst('-23.5601', '999');
    expect(await falha((_) => json(corpo)), contains('inesperado'));
  });

  test('um lugar com defeito não esconde os outros', () async {
    final corpo = jsonDecode(_exemplo) as Map<String, dynamic>;
    final bom = (corpo['pontos'] as List).single as Map<String, dynamic>;
    corpo['pontos'] = [
      {...bom, 'categoria': 'desconhecida'},
      bom,
      'lixo',
    ];
    final r = await buscar((_) => json(jsonEncode(corpo)));
    expect((r as Ok<LugaresProximos>).valor.lugares.single.id, bom['id']);
  });

  test('lê o fuso sem horário e a programação sem fim', () async {
    final corpo = jsonDecode(_exemplo) as Map<String, dynamic>;
    final bar = (corpo['pontos'] as List).single as Map<String, dynamic>;
    bar['horario'] = null;
    bar['fusoMinutos'] = -240;
    ((bar['programacao'] as List).single as Map)['fim'] = null;
    final r = await buscar((_) => json(jsonEncode(corpo)));
    final lido = (r as Ok<LugaresProximos>).valor.lugares.single;
    expect(lido.fusoMinutos, -240);
    expect(lido.programacao.single.fim, isNull);
  });

  test('monta o endereço, com ou sem caminho na API', () async {
    for (final (api, caminho) in [
      ('https://api.exemplo.com', '/v1/pontos'),
      ('https://exemplo.com/kairos/', '/kairos/v1/pontos'),
    ]) {
      late Uri pedido;
      await buscar((r) {
        pedido = r.url;
        return json(_exemplo);
      }, api: api);
      expect(pedido.path, caminho);
      expect(pedido.queryParameters, {'lat': '-23.5614', 'lng': '-46.6559'});
    }
  });

  test('manda o raio só quando se pede um', () async {
    late Uri pedido;
    await LugaresServidor(
      MockClient((r) async {
        pedido = r.url;
        return json(_exemplo);
      }),
      Uri.parse('https://api.exemplo.com'),
    ).buscar(ondeEstou, metros: 5000, alemDe: 3000);
    expect(pedido.queryParameters['raio'], '5000');
    expect(pedido.queryParameters['alemDe'], '3000');
  });

  test('cada problema vira uma mensagem', () async {
    expect(await falha((_) => json('{}', 503)), contains('fora do ar'));
    expect(await falha((_) => json('{}', 429)), contains('Espere'));
    expect(await falha((_) => json('{}')), contains('inesperado'));
    expect(await falha((_) => json('<html>')), contains('inesperado'));
    expect(
      await falha((_) => throw http.ClientException('sem rede')),
      contains('Sem conexão'),
    );
    expect(
      await falha((_) => throw const HandshakeException('certificado')),
      contains('Sem conexão'),
    );
    expect(await falha((_) => throw TimeoutException('')), contains('demorou'));
  });
}
