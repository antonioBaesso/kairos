import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/core/idioma.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/cliente_identificado.dart';
import 'package:server/data/detalhes_osm.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/pedido_externo.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/detalhes.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:server/http/json_pontos.dart';
import 'package:test/test.dart';

http.Response json(Object corpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), 200);

Map<String, Object?> linha(String item, Map<String, String> valores) => {
  'i': {'value': 'http://www.wikidata.org/entity/$item'},
  for (final MapEntry(:key, :value) in valores.entries) key: {'value': value},
};

void main() {
  late List<String> log;
  late List<http.Request> pedidos;
  setUp(() {
    log = [];
    pedidos = [];
  });

  Future<List<Ponto>> buscar(
    Map<String, Map<String, String>> lugares, {
    http.Response Function()? wikidata,
    http.Response Function(http.Request)? wikipedia,
  }) async {
    final cliente = MockClient((p) async {
      pedidos.add(p);
      if (p.url.host == 'overpass-api.de') {
        return json({
          'elements': [
            for (final (i, MapEntry(key: nome, value: marcas))
                in lugares.entries.indexed)
              {
                'type': 'node',
                'id': i,
                'lat': -23.56 + i / 1000,
                'lon': -46.66,
                'tags': {'tourism': 'museum', 'name': nome, ...marcas},
              },
          ],
        });
      }
      if (p.url.host == 'query.wikidata.org' &&
          p.url.queryParameters['query']!.contains('VALUES')) {
        return wikidata!();
      }
      if (p.url.host.endsWith('wikipedia.org')) return wikipedia!(p);
      return json({
        'results': {'bindings': <Object>[]},
        'query': {'pages': <Object>[]},
      });
    });
    final r = await FonteOpenStreetMap(
      pausar: (_) async {},
      cliente: cliente,
      relogio: const RelogioSistema(),
      registrar: log.add,
    ).buscar(const Area(centro: Coordenada(-23.56, -46.66), raioMetros: 3000));
    return (r as Ok<List<Ponto>>).valor;
  }

  test('lê telefone, Instagram e comodidades do OpenStreetMap', () {
    expect(
      detalhesOsm(const {
        'phone': '+55 11  5555-0100; +55 11 5555-0101',
        'contact:instagram': 'https://www.instagram.com/museu.sp/?hl=pt',
        'wheelchair': 'yes',
        'internet_access': 'wlan',
        'fee': 'yes',
        'delivery': 'no',
      }),
      const Detalhes(
        telefone: '+55 11 5555-0100',
        instagram: 'museu.sp',
        comodidades: ['acessivel', 'wifi'],
      ),
    );
    expect(detalhesOsm(const {}), const Detalhes());
  });

  test('o que não é telefone nem perfil fica de fora', () {
    for (final lixo in ['', '123', 'ligue já', 'tel:*#06#', 5, null]) {
      expect(lerTelefone(lixo), isNull, reason: '$lixo');
    }
    for (final (valor, perfil) in [
      ('@bar_do_ze', 'bar_do_ze'),
      ('instagram.com/bar', 'bar'),
      ('https://exemplo.com/bar', null),
      ('https://www.instagram.com/', null),
      ('instagram.com', null),
      ('bar do zé', null),
      (null, null),
    ]) {
      expect(lerInstagram(valor), perfil, reason: '$valor');
    }
  });

  test('Wikidata e Wikipédia completam, sem trocar o que o mapa diz', () async {
    final pontos = await buscar(
      {
        'Sem nada': {'wikidata': 'Q1'},
        'Com site': {'wikidata': 'Q2', 'website': 'https://do-mapa.org'},
        'Sem item': {},
      },
      wikidata: () => json({
        'results': {
          'bindings': [
            linha('Q1', {
              'site': 'https://oficial.org/',
              'telefone': '+55-11-5555-0100',
              'instagram': 'oficial',
              'portugues': 'https://pt.wikipedia.org/wiki/Museu_%C3%81',
              'ingles': 'https://en.wikipedia.org/wiki/Museum_A',
            }),
            linha('Q1', {'site': 'https://segundo.org/'}),
            linha('Q2', {
              'site': 'https://do-wikidata.org/',
              'portugues': 'https://malicioso.org/wiki/Museu',
            }),
          ],
        },
      }),
      wikipedia: (p) => json({
        'query': {
          'pages': [
            {
              'title': p.url.queryParameters['titles'],
              'extract': 'Texto de\n${p.url.host}.',
            },
          ],
        },
      }),
    );
    final [semNada, comSite, semItem] = pontos;
    expect(semNada.site, 'https://oficial.org/');
    expect(
      semNada.detalhes,
      const Detalhes(
        telefone: '+55-11-5555-0100',
        instagram: 'oficial',
        resumos: {
          Idioma.portugues: (
            texto: 'Texto de pt.wikipedia.org.',
            pagina: 'https://pt.wikipedia.org/wiki/Museu_%C3%81',
          ),
          Idioma.ingles: (
            texto: 'Texto de en.wikipedia.org.',
            pagina: 'https://en.wikipedia.org/wiki/Museum_A',
          ),
        },
      ),
    );
    expect(comSite.site, 'https://do-mapa.org');
    expect(comSite.detalhes, const Detalhes());
    expect(semItem.detalhes, const Detalhes());
    expect(log, isEmpty);

    // Cada pessoa recebe o resumo na língua dela
    for (final (lingua, texto) in [
      (Idioma.portugues, 'Texto de pt.wikipedia.org.'),
      (Idioma.ingles, 'Texto de en.wikipedia.org.'),
    ]) {
      final corpo = comIdioma(
        lingua,
        () => pontoParaJson(PontoAgora(semNada, aberto: null)),
      );
      expect(
        corpo['detalhes'],
        containsPair('resumo', containsPair('texto', texto)),
      );
    }
  });

  test('resumos só dos 40 mais próximos, para caber no limite', () async {
    await buscar(
      {
        for (var i = 1; i <= 60; i++) 'Museu $i': {'wikidata': 'Q$i'},
      },
      // O Wikidata responde em qualquer ordem
      wikidata: () => json({
        'results': {
          'bindings': [
            for (var i = 60; i >= 1; i--)
              linha('Q$i', {
                'ingles': 'https://en.wikipedia.org/wiki/Museum_$i',
              }),
          ],
        },
      }),
      wikipedia: (_) => json({
        'query': {'pages': <Object>[]},
      }),
    );
    final titulos = [
      for (final p in pedidos)
        if (p.url.host == 'en.wikipedia.org')
          p.url.queryParameters['titles']!.split('|'),
    ];
    expect(titulos.map((t) => t.length), [20, 20]);
    expect(titulos.expand((t) => t), [
      for (var i = 1; i <= 40; i++) 'Museum $i',
    ]);
  });

  test('o contato vai a quem não recebe chave, se for um contato', () async {
    final cliente = MockClient((p) async {
      pedidos.add(p);
      return http.Response('', 200);
    });
    expect(ClienteIdentificado.criar(cliente, 'fulano'), isNull);
    expect(ClienteIdentificado.criar(cliente, 'a@b.org)\nx: y'), isNull);
    final identificado = ClienteIdentificado.criar(
      cliente,
      'https://exemplo.org',
    )!;
    for (final chave in [null, 'Bearer x']) {
      await pedirForaComPrazo(
        identificado,
        'GET',
        Uri.https('exemplo.org'),
        prazo: const Duration(seconds: 1),
        autorizacao: chave,
      );
    }
    expect(pedidos.map((p) => p.headers['user-agent']), [
      'KairosApp/1.0 (https://exemplo.org)',
      'KairosApp/1.0',
    ]);
  });

  test('sem item no Wikidata, nada é pedido', () async {
    await buscar({'Sem item': {}});
    expect(
      pedidos.map((p) => p.url.queryParameters['query'] ?? ''),
      everyElement(isNot(contains('VALUES'))),
    );
  });

  test('Wikidata ou Wikipédia fora do ar não escondem os lugares', () async {
    const museu = {
      'Museu': {'wikidata': 'Q1', 'phone': '+55 11 5555-0100'},
    };
    final semWikidata = await buscar(
      museu,
      wikidata: () => http.Response('', 503),
    );
    expect(semWikidata.single.detalhes.telefone, '+55 11 5555-0100');
    expect(log, ['Wikidata: resposta fora do formato']);

    log.clear();
    final semWikipedia = await buscar(
      museu,
      wikidata: () => json({
        'results': {
          'bindings': [
            linha('Q1', {
              'site': 'https://oficial.org',
              'ingles': 'https://en.wikipedia.org/wiki/A',
            }),
          ],
        },
      }),
      wikipedia: (_) => http.Response('', 503),
    );
    expect(semWikipedia.single.site, 'https://oficial.org');
    expect(semWikipedia.single.detalhes.resumos, isEmpty);
    expect(log, ['Wikipédia: resposta fora do formato']);
  });
}
