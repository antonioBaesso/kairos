import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/fotos_commons.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

http.Response json(Object corpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), 200);

http.Response gravada(String nome) => http.Response.bytes(
  File('test/respostas/$nome.json').readAsBytesSync(),
  200,
);

Map<String, Object?> lugar(int id, String nome, Map<String, String> marcas) => {
  'type': 'node',
  'id': id,
  'lat': -23.56 + id / 1000,
  'lon': -46.66,
  'tags': {'tourism': 'museum', 'name': nome, ...marcas},
};

Map<String, Object?> pagina(
  String titulo, {
  String licenca = 'CC BY-SA 4.0',
  String? autor = 'Ana',
  String tipo = 'image/jpeg',
  String miniatura = 'https://thumb.wikimedia.org/500px-a.jpg',
}) => {
  'title': titulo,
  'imageinfo': [
    {
      'thumburl': miniatura,
      'descriptionurl': 'https://commons.wikimedia.org/wiki/a',
      'mime': tipo,
      'extmetadata': {
        'LicenseShortName': {'value': licenca},
        if (autor != null) 'Artist': {'value': autor},
      },
    },
  ],
};

void main() {
  late List<String> log;
  late List<http.Request> pedidos;
  setUp(() {
    log = [];
    pedidos = [];
  });

  http.Client rede(
    http.Response Function(http.Request p) wikimedia, {
    List<Object> lugares = const [],
    List<Object> porPerto = const [],
  }) => MockClient((p) async {
    if (p.url.host == 'overpass-api.de') return json({'elements': lugares});
    if (p.url.host == 'query.wikidata.org') {
      return json({
        'results': {'bindings': porPerto},
      });
    }
    pedidos.add(p);
    return wikimedia(p);
  });

  Future<List<Ponto>> buscar(http.Client cliente) async =>
      (await FonteOpenStreetMap(
                pausar: (_) async {},
                cliente: cliente,
                relogio: const RelogioSistema(),
                registrar: log.add,
              ).buscar(
                const Area(
                  centro: Coordenada(-23.56, -46.66),
                  raioMetros: 3000,
                ),
              )
              as Ok<List<Ponto>>)
          .valor;

  Future<Map<String, FotoLivre>> arquivo(Map<String, Object?> resposta) =>
      FotosDoCommons(
        cliente: rede(
          (_) => json({
            'query': {
              'pages': [resposta],
            },
          }),
        ),
        registrar: log.add,
      ).procurar(['File:a.jpg']);

  test('lugar com item no Wikidata ganha foto, autor e licença', () async {
    final pontos = await buscar(
      rede(
        lugares: [
          lugar(1, 'MASP', {'wikidata': 'Q82941'}),
          lugar(2, 'Museu sem item', {}),
          lugar(3, 'Museu sem imagem', {'wikidata': 'Q1140126'}),
        ],
        (p) =>
            gravada(p.url.host == 'www.wikidata.org' ? 'wikidata' : 'commons'),
      ),
    );

    final masp = pontos.singleWhere((p) => p.nome == 'MASP');
    expect(
      masp.foto,
      allOf(startsWith('https://'), contains('500px'), isNot(contains('?'))),
    );
    expect(masp.creditoFoto!.autor, isNot(contains('<')));
    expect(masp.creditoFoto!.autor, isNotEmpty);
    expect(masp.creditoFoto!.licenca, startsWith('CC'));
    expect(
      masp.creditoFoto!.pagina,
      startsWith('https://commons.wikimedia.org/wiki/File:'),
    );
    expect(
      pontos.where((p) => p.nome != 'MASP').map((p) => p.foto),
      everyElement(isNull),
    );
    expect(pedidos.first.url.queryParameters['titles'], 'Q82941|Q1140126');
    expect(
      pedidos.map((p) => p.headers['user-agent']),
      everyElement('KairosApp/1.0'),
    );
    expect(log, isEmpty);
  });

  test('sem nada a procurar, não pede nada ao Wikimedia', () async {
    final pontos = await buscar(
      rede(
        lugares: [
          lugar(1, 'A', {'wikidata': 'lixo'}),
          lugar(2, 'B', {'wikimedia_commons': 'Category:Museu'}),
        ],
        (_) => fail('não deveria pedir'),
      ),
    );
    expect(pontos, hasLength(2));
    expect(pedidos, isEmpty);
  });

  test('Wikimedia fora do ar não esconde os lugares', () async {
    for (final resposta in [http.Response('', 503), http.Response('{', 200)]) {
      log.clear();
      final pontos = await buscar(
        rede(
          lugares: [
            lugar(1, 'MASP', {'wikidata': 'Q82941'}),
          ],
          (_) => resposta,
        ),
      );
      expect(pontos.single.foto, isNull);
      expect(log.single, startsWith('Wikimedia: '));
    }
  });

  test('Wikimedia lento atrasa os lugares no máximo 5 segundos', () {
    fakeAsync((tempo) {
      List<Ponto>? pontos;
      buscar(
        MockClient((p) async {
          if (p.url.host == 'query.wikidata.org') return http.Response('', 503);
          if (p.url.host == 'overpass-api.de') {
            return json({
              'elements': [
                lugar(1, 'MASP', {'wikidata': 'Q82941'}),
              ],
            });
          }
          await Future<void>.delayed(const Duration(minutes: 1));
          return http.Response('', 200);
        }),
      ).then((r) => pontos = r);
      tempo.elapse(const Duration(seconds: 6));
      expect(pontos, hasLength(1));
      tempo.elapse(const Duration(minutes: 2));
    });
  });

  test('pede em lotes de 50, sem repetir', () async {
    await FotosDoCommons(
      cliente: rede(
        (_) => json({
          'query': {'pages': <Object>[]},
        }),
      ),
      registrar: log.add,
    ).procurar([for (var i = 0; i < 120; i++) 'Q${i % 60}']);
    expect(
      pedidos.map((p) => p.url.queryParameters['titles']!.split('|').length),
      [50, 10],
    );
  });

  test('vizinhos do mesmo tipo com a mesma foto viram um lugar só', () async {
    const foto = {'wikimedia_commons': 'File:a.jpg'};
    const horario = {'opening_hours': 'Mo-Su 10:00-18:00'};
    final pontos = await buscar(
      rede(
        lugares: [
          lugar(1, 'Museu X - Prédio Y', foto),
          lugar(2, 'Museu X', foto),
          lugar(3, 'Café do Museu', {...foto, 'amenity': 'restaurant'}),
          lugar(5, 'Anexo distante', foto),
          lugar(6, 'Anexo com horário', {...foto, ...horario}),
        ],
        (_) => json({
          'query': {
            'pages': [pagina('File:a.jpg')],
          },
        }),
      ),
    );
    expect(pontos.map((p) => p.nome), [
      'Museu X',
      'Café do Museu',
      'Anexo com horário',
    ]);
  });

  test('entre repetidos, a foto de um vale para o que fica', () async {
    final pontos = await buscar(
      rede(
        lugares: [
          {
            ...lugar(1, 'MASP', {'wikimedia_commons': 'File:A_b.jpg'}),
            'lat': -23.56,
          },
          {
            ...lugar(2, 'MASP', {'opening_hours': '10:00-18:00'}),
            'lat': -23.56,
          },
        ],
        (_) => json({
          'query': {
            'pages': [pagina('File:A b.jpg')],
          },
        }),
      ),
    );
    expect(pontos.single.id, 'osm-n2');
    expect(pontos.single.horario, isNotNull);
    expect(pontos.single.foto, isNotNull);
  });

  test(
    'foto sem licença, autor, endereço ou formato aceito fica fora',
    () async {
      for (final ruim in [
        pagina('File:a.jpg', licenca: ' '),
        pagina('File:a.jpg', autor: null),
        pagina('File:a.jpg', tipo: 'image/svg+xml'),
        pagina('File:a.jpg', miniatura: 'https://exemplo.com/a.jpg'),
        pagina('File:a.jpg', miniatura: 'http://thumb.wikimedia.org/a.jpg'),
        {'title': 'File:a.jpg', 'missing': true},
      ]) {
        expect(await arquivo(ruim), isEmpty, reason: '$ruim');
      }
      final livre = await arquivo(
        pagina('File:a.jpg', autor: null, licenca: 'Public domain'),
      );
      expect(livre.values.single.credito.autor, isNull);
    },
  );

  test('o autor sai do HTML sem marcas nem texto escondido', () async {
    for (final (html, autor) in [
      ('<a href="//x">Ana &amp; Bia</a>, 2020', 'Ana & Bia, 2020'),
      (
        '<bdi>Sem nome</bdi><span style="display: none;">Sem nome</span>',
        'Sem nome',
      ),
    ]) {
      final fotos = await arquivo(pagina('File:a.jpg', autor: html));
      expect(fotos.values.single.credito.autor, autor);
    }
  });

  Map<String, Object?> vizinho(String nome, double lat) => {
    'nome': {'value': nome},
    'local': {'value': 'Point(-46.66 $lat)'},
    'foto': {
      'value': 'http://commons.wikimedia.org/wiki/Special:FilePath/Pra%C3%A7a%20b.jpg',
    },
  };

  test(
    'sem ligação no mapa, vale o mesmo nome por perto no Wikidata',
    () async {
      final pontos = await buscar(
        rede(
          lugares: [
            lugar(1, 'Praça Bela', {}),
            lugar(2, 'Outra Praça', {}),
            lugar(3, 'Longe', {}),
          ],
          porPerto: [
            vizinho('PRACA BELA', -23.5595),
            vizinho('Longe', -23.55),
            {'nome': 'quebrado'},
          ],
          (_) => json({
            'query': {
              'pages': [pagina('File:Praça b.jpg')],
            },
          }),
        ),
      );
      expect(
        [
          for (final p in pontos)
            if (p.foto != null) p.nome,
        ],
        ['Praça Bela'],
      );
      expect(pedidos.single.url.queryParameters['titles'], 'File:Praça b.jpg');
    },
  );

  test('Wikidata lento ou fora do ar não atrasa nem esconde os lugares', () {
    fakeAsync((tempo) {
      List<Ponto>? pontos;
      buscar(
        MockClient((p) async {
          if (p.url.host == 'overpass-api.de') {
            return json({
              'elements': [lugar(1, 'Praça', {})],
            });
          }
          await Future<void>.delayed(const Duration(minutes: 1));
          return http.Response('', 503);
        }),
      ).then((r) => pontos = r);
      tempo.elapse(const Duration(seconds: 5));
      expect(pontos, hasLength(1));
      expect(log.single, startsWith('Wikidata: '));
      tempo.elapse(const Duration(minutes: 2));
    });
  });
}
