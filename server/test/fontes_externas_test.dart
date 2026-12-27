import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/fonte_ticketmaster.dart';
import 'package:server/data/fuso.dart';
import 'package:server/data/geohash.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

final class RelogioParado implements Relogio {
  @override
  DateTime agora() => DateTime.utc(2026, 12, 27, 15);
}

const area = Area(centro: Coordenada(-23.56, -46.66), raioMetros: 3800);
const chave = 'chave-secreta-de-teste';

http.Response gravada(String nome) => http.Response.bytes(
  File('test/respostas/$nome.json').readAsBytesSync(),
  200,
);

http.Response json(Object corpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), 200);

/// As fotos têm testes próprios; aqui o Wikidata não conhece lugar nenhum.
final class _SemFotosPorPerto extends http.BaseClient {
  _SemFotosPorPerto(this._cliente);

  final http.Client _cliente;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest pedido) async =>
      pedido.url.host == 'query.wikidata.org'
      ? http.StreamedResponse(
          Stream.value(utf8.encode('{"results": {"bindings": []}}')),
          200,
        )
      : _cliente.send(pedido);
}

void main() {
  late List<String> log;
  setUp(() => log = []);

  FontePontos osm(http.Client cliente) => FonteOpenStreetMap(
    pausar: (_) async {},
    cliente: _SemFotosPorPerto(cliente),
    relogio: RelogioParado(),
    registrar: log.add,
  );
  FontePontos eventos(http.Client cliente) => FonteTicketmaster(
    cliente: cliente,
    chave: chave,
    relogio: RelogioParado(),
    registrar: log.add,
  );
  Future<List<Ponto>> lugares(FontePontos fonte) async =>
      (await fonte.buscar(area) as Ok<List<Ponto>>).valor;

  group('OpenStreetMap', () {
    test('lê a resposta gravada', () async {
      late http.Request pedido;
      final pontos = await lugares(
        osm(
          MockClient((p) async {
            pedido = p;
            return gravada('overpass');
          }),
        ),
      );
      expect(pedido.method, 'POST');
      expect(pedido.url.host, 'overpass-api.de');
      expect(pedido.headers['user-agent'], 'KairosApp/1.0');
      expect(
        pedido.bodyFields['data'],
        allOf(contains('around:3800,-23.56,-46.66'), contains('nightclub')),
      );

      final cinema = pontos.singleWhere((p) => p.nome == 'Reserva Cultural');
      expect(cinema.id, 'osm-n2637738326');
      expect(cinema.categoria, Categoria.cinema);
      expect(cinema.fusoMinutos, -180);
      expect(cinema.foto, isNull);
      // "Su-Fr 10:00-22:00; Sa 10:00-00:00", num domingo
      bool aberto(int hora, int minuto) => cinema.horario!.abertoEm(
        DateTime.utc(2026, 12, 27, hora + 3, minuto),
      );
      expect(
        [aberto(9, 59), aberto(10, 0), aberto(20, 0)],
        [false, true, true],
      );

      final semHorario = pontos.singleWhere((p) => p.nome == 'La Cabaleriza');
      expect(semHorario.horario, isNull);
      expect(
        semHorario.endereco,
        'Alameda Campinas, 530 · Jardim Paulista, São Paulo',
      );
      // No mapa como terreno e como prédio, com o mesmo nome
      expect(
        pontos.where((p) => p.nome == 'Museu de Arte de São Paulo'),
        hasLength(1),
      );
    });

    test('entre repetidos, fica o que informa o horário', () async {
      final pontos = await lugares(
        osm(
          MockClient(
            (_) async => json({
              'elements': [
                for (final (id, horario) in const [
                  (1, null),
                  (2, '10:00-22:00'),
                  (3, null),
                ])
                  {
                    'type': 'node',
                    'id': id,
                    'lat': -23.5,
                    'lon': -46.6,
                    'tags': {
                      'amenity': 'bar',
                      'name': 'Bar',
                      'opening_hours': ?horario,
                    },
                  },
              ],
            }),
          ),
        ),
      );
      expect(pontos.single.id, 'osm-n2');
      expect(pontos.single.horario, isNotNull);
    });

    test('ignora o que veio sem nome, posição ou categoria', () async {
      final pontos = await lugares(
        osm(
          MockClient(
            (_) async => json({
              'elements': [
                {'type': 'node', 'id': 1, 'lat': 0, 'lon': 0},
                'lixo',
                for (final marcas in [
                  {'amenity': 'bar'},
                  {'amenity': 'bar', 'name': '  '},
                  {'amenity': 'bank', 'name': 'Banco'},
                  {'amenity': 'nightclub', 'name': 'Boa\n festa'},
                ])
                  {
                    'type': 'node',
                    'id': 2,
                    'lat': -23.5,
                    'lon': -46.6,
                    'tags': marcas,
                  },
                {
                  'type': 'way',
                  'id': 3,
                  'tags': {'amenity': 'bar', 'name': 'Sem posição'},
                },
              ],
            }),
          ),
        ),
      );
      expect(pontos.single.nome, 'Boa festa');
      expect(pontos.single.categoria, Categoria.balada);
    });
  });

  group('Ticketmaster', () {
    test('agrupa os eventos por local, só com hora marcada', () async {
      late http.Request pedido;
      final pontos = await lugares(
        eventos(
          MockClient((p) async {
            pedido = p;
            return gravada('ticketmaster');
          }),
        ),
      );
      expect(pedido.url.queryParameters, {
        'apikey': chave,
        'geoPoint': geohash(area.centro),
        'radius': '4',
        'unit': 'km',
        // Doze horas antes: um show em andamento continua na lista
        'startDateTime': '2026-12-27T03:00:00Z',
        'endDateTime': '2026-12-28T15:00:00Z',
        'sort': 'date,asc',
        'size': '200',
        'locale': '*',
      });
      final casa = pontos.single;
      expect(casa.id, 'tm-v1');
      expect(casa.nome, 'Casa de Exemplo');
      expect(casa.categoria, Categoria.balada);
      expect(casa.endereco, 'Rua de Exemplo, 10 · São Paulo');
      expect(casa.horario, isNull);
      expect(casa.fusoMinutos, -180);
      expect(casa.programacao.map((p) => (p.titulo, p.inicio, p.fim)), [
        ('Noite de jazz', DateTime.utc(2026, 12, 29), null),
        (
          'Festival de samba',
          DateTime.utc(2026, 12, 30),
          DateTime.utc(2026, 12, 30, 3),
        ),
      ]);
    });

    test('o que está acontecendo fica; o que já passou, não', () async {
      Map<String, Object> evento(String titulo, String inicio, String? fim) => {
        'name': titulo,
        'dates': {
          'start': {'dateTime': inicio},
          if (fim != null) 'end': {'dateTime': fim},
        },
        '_embedded': {
          'venues': [
            {
              'id': titulo,
              'name': titulo,
              'location': {'latitude': '-23.56', 'longitude': '-46.66'},
            },
          ],
        },
      };
      // Agora são 15h
      final pontos = await lugares(
        eventos(
          MockClient(
            (_) async => json({
              'page': {'totalElements': 3},
              '_embedded': {
                'events': [
                  evento('já', '2026-12-27T13:00:00Z', '2026-12-27T17:00:00Z'),
                  evento('fim', '2026-12-27T11:00:00Z', '2026-12-27T14:00:00Z'),
                  evento('sem fim', '2026-12-27T14:00:00Z', null),
                ],
              },
            }),
          ),
        ),
      );
      expect(pontos.map((p) => p.nome), ['já']);
    });

    test('sem eventos por perto, a lista é vazia', () async {
      final vazia = MockClient(
        (_) async => json({
          'page': {'totalElements': 0},
        }),
      );
      expect(await lugares(eventos(vazia)), isEmpty);
    });

    test('sem saber o fim, o evento vale até começar', () {
      final inicio = DateTime.utc(2026, 12, 29);
      final p = Programacao(titulo: 'x', descricao: '', inicio: inicio);
      expect(
        p.aindaValeEm(inicio.subtract(const Duration(minutes: 1))),
        isTrue,
      );
      expect(p.aindaValeEm(inicio), isFalse);
    });
  });

  for (final (nome, criar) in [
    ('OpenStreetMap', osm),
    ('Ticketmaster', eventos),
  ]) {
    for (final (caso, responder) in <(String, MockClientHandler)>[
      ('erro da fonte', (_) async => http.Response('ocupado', 429)),
      ('página no lugar do JSON', (_) async => http.Response('<html>', 200)),
      ('outro formato', (_) async => json([1])),
      (
        'consulta interrompida',
        (_) async =>
            json({'elements': <Object>[], 'remark': 'runtime error: timeout'}),
      ),
      ('sem rede', (p) async => throw http.ClientException('sem rede', p.url)),
      (
        'certificado recusado',
        (_) async => throw const HandshakeException('recusado'),
      ),
    ]) {
      test('$nome, $caso: falha sem chave nem posição no log', () async {
        final r = await criar(MockClient(responder)).buscar(area);
        expect((r as Erro).falha, isA<FonteIndisponivel>());
        expect(log, isNotEmpty);
        expect(log, everyElement(startsWith('$nome: ')));
        expect(
          log,
          everyElement(isNot(anyOf(contains(chave), contains('-23.56')))),
        );
      });
    }

    test('$nome: vencido o prazo, desiste e fecha a conexão', () {
      fakeAsync((async) {
        var fechou = false;
        Result<List<Ponto>>? r;
        criar(
          MockClient.streaming((p, _) {
            (p as http.Abortable).abortTrigger!.then((_) => fechou = true);
            return Completer<http.StreamedResponse>().future;
          }),
        ).buscar(area).then((v) => r = v);
        async.elapse(const Duration(seconds: 80));
        expect(r, isA<Erro<List<Ponto>>>());
        expect(fechou, isTrue);
        expect(
          log.first,
          allOf(startsWith('$nome: '), endsWith('demorou demais')),
        );
      });
    });
  }

  test('fuso do lugar, com horário de verão', () {
    final (verao, inverno) = (DateTime.utc(2026, 7, 1), DateTime.utc(2026));
    const lisboa = Coordenada(38.7223, -9.1393);
    expect(fusoEm(const Coordenada(-3.119, -60.0217), verao), -240);
    expect(fusoEm(const Coordenada(-23.5614, -46.6559), inverno), -180);
    expect((fusoEm(lisboa, verao), fusoEm(lisboa, inverno)), (60, 0));
  });

  test('Fernando de Noronha não fica no fuso da África', () {
    const vila = Coordenada(-3.8408, -32.4107);
    expect(fusoEm(vila, DateTime.utc(2026, 7)), -120);
  });

  test('toda cidade que o app oferece tem fuso', () {
    final cidades = File(
      '../apps/mobile/lib/features/mapa/data/cidades_embutidas.dart',
    ).readAsStringSync();
    final pontos = RegExp(r'Coordenada\((-?[\d.]+), (-?[\d.]+)\)')
        .allMatches(cidades)
        .map((m) => Coordenada(double.parse(m[1]!), double.parse(m[2]!)))
        .toList();
    expect(pontos, hasLength(greaterThan(50)));
    for (final p in pontos) {
      expect(fusoEm(p, DateTime.utc(2026)), isNotNull, reason: '$p');
    }
    const amsterda = Coordenada(52.3702, 4.8952);
    expect(fusoEm(amsterda, DateTime.utc(2026)), 60);
    expect(fusoEm(amsterda, DateTime.utc(2026, 7)), 120);
  });

  test('geohash', () {
    expect(geohash(const Coordenada(57.64911, 10.40744)), 'u4pruyd');
  });
}
