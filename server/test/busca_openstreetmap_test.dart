import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/result.dart';
import 'package:server/data/busca_openstreetmap.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/planejador.dart';
import 'package:test/test.dart';

const casa = Coordenada(-23.56141234, -46.65591234);
final hora = DateTime.utc(2026, 12, 28, 18);

http.Response json(Object corpo) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), 200);

void main() {
  late List<String> log;
  setUp(() => log = []);
  http.Client cliente(http.Response Function() resposta) =>
      MockClient((_) async => resposta());

  final etapa = Etapa(
    tipo: TipoEtapa.restaurante,
    chegada: hora,
    minutos: 60,
    palavras: const ['Japonês', 'sushi"];out;', 'x'],
  );
  Map<String, Object?> lugar(int id, Map<String, String> marcas) => {
    'type': 'node',
    'id': id,
    'lat': -23.56 - id / 1000,
    'lon': -46.65,
    'tags': {
      if (!marcas.containsKey('leisure') && !marcas.containsKey('tourism'))
        'amenity': 'restaurant',
      ...marcas,
    },
  };

  test('as palavras do modelo não mudam a consulta', () {
    final consulta = consultaDasEtapas(casa, [etapa]);
    expect(consulta, contains('j(a|á|â|ã)p'));
    expect(consulta, isNot(contains('"];out;')));
    expect('out '.allMatches(consulta), hasLength(1));
  });

  test('procura pelo nome o lugar que continua no roteiro', () {
    final consulta = consultaDasEtapas(casa, [
      Etapa(
        tipo: TipoEtapa.bar,
        chegada: hora,
        minutos: 60,
        manter: "Bar d'Hotel",
      ),
    ]);
    final nome = RegExp(
      RegExp(r'\["name"~"(.+?)",i\]').firstMatch(consulta)![1]!,
      caseSensitive: false,
    );
    expect(nome.hasMatch("Bar d'Hotel"), isTrue);
    expect(nome.hasMatch('Outro bar'), isFalse);
  });

  test('quem combina vem antes, mesmo mais longe', () async {
    final r = await BuscaOpenStreetMap(
      pausar: (_) async {},
      cliente: cliente(
        () => json({
          'elements': [
            lugar(1, {'name': 'Cantina'}),
            lugar(9, {'name': 'Nakombi', 'cuisine': 'sushi;japanese'}),
            lugar(2, {'name': 'Bar', 'amenity': 'bar'}),
            lugar(3, {}),
          ],
        }),
      ),
      registrar: log.add,
    ).buscar(casa, [etapa]);
    // A palavra perigosa vira "sushi out" e não acha nada
    final achados = (r as Ok<List<List<Candidato>>>).valor.single;
    expect(achados.map((c) => c.ponto.nome), ['Cantina', 'Nakombi']);

    final r2 =
        await BuscaOpenStreetMap(
          pausar: (_) async {},
          cliente: cliente(
            () => json({
              'elements': [
                lugar(1, {'name': 'Cantina', 'lgbtq': 'welcome'}),
                lugar(9, {'name': 'Nakombi', 'cuisine': 'sushi;japanese'}),
              ],
            }),
          ),
          registrar: log.add,
        ).buscar(casa, [
          Etapa(
            tipo: TipoEtapa.restaurante,
            chegada: hora,
            minutos: 60,
            palavras: const ['sushi'],
          ),
          Etapa(
            tipo: TipoEtapa.restaurante,
            chegada: hora,
            minutos: 60,
            lgbt: true,
          ),
        ]);
    final [sushi, lgbt] = (r2 as Ok<List<List<Candidato>>>).valor;
    expect(sushi.first.ponto.nome, 'Nakombi');
    expect(sushi.map((c) => c.combina), [true, false]);
    expect(lgbt.first.detalhe, 'aceita LGBT');
  });

  Future<List<Candidato>> achar(
    Etapa etapa,
    List<Map<String, Object?>> elementos,
  ) async {
    final r = await BuscaOpenStreetMap(
      pausar: (_) async {},
      cliente: cliente(() => json({'elements': elementos})),
      registrar: log.add,
    ).buscar(casa, [etapa]);
    return (r as Ok<List<List<Candidato>>>).valor.single;
  }

  test('clube gay: vale a marca LGBT, e não a palavra no nome', () async {
    final achados = await achar(
      Etapa(
        tipo: TipoEtapa.balada,
        chegada: hora,
        minutos: 120,
        lgbt: true,
        palavras: const ['gay', 'gay club', 'boate'],
      ),
      [
        lugar(1, {'amenity': 'nightclub', 'name': 'Lab Club'}),
        lugar(2, {'amenity': 'nightclub', 'name': 'Mono', 'lgbtq': 'welcome'}),
        lugar(9, {'amenity': 'nightclub', 'name': 'Aloka', 'lgbtq': 'primary'}),
      ],
    );
    expect(achados.map((c) => c.ponto.nome), ['Aloka', 'Mono', 'Lab Club']);
    expect(achados.map((c) => c.lgbt), [true, true, false]);
    expect(achados.map((c) => c.combina), [true, true, false]);
    expect(achados.map((c) => c.detalhe), ['LGBT', 'aceita LGBT', '']);
  });

  test('sauna só traz saunas', () async {
    final etapa = Etapa(
      tipo: TipoEtapa.sauna,
      chegada: hora,
      minutos: 120,
      palavras: const ['sauna'],
    );
    final consulta = consultaDasEtapas(casa, [etapa]);
    expect(consulta, contains('["leisure"~"^(sauna)\$"]'));
    final achados = await achar(etapa, [
      lugar(1, {'name': 'Cantina da Sauna'}),
      lugar(2, {'leisure': 'sauna', 'name': 'Xingu'}),
      lugar(3, {'tourism': 'hotel', 'name': 'Hotel comum'}..['sauna'] = 'yes'),
      lugar(4, {
        'tourism': 'hotel',
        'sauna': 'yes',
        'lgbtq': 'only',
        'name': 'Hotel Chilli',
      }),
    ]);
    expect(achados.map((c) => c.ponto.nome), ['Xingu', 'Hotel Chilli']);
    expect(achados.map((c) => c.combina), [true, true]);
    expect(achados.map((c) => c.ponto.adulto), [false, true]);
  });

  test('clube comum não traz primeiro o voltado ao público LGBT', () async {
    final achados = await achar(
      Etapa(tipo: TipoEtapa.balada, chegada: hora, minutos: 120),
      [
        lugar(1, {'amenity': 'nightclub', 'name': 'Aloka', 'lgbtq': 'primary'}),
        lugar(9, {'amenity': 'nightclub', 'name': 'Lab Club'}),
      ],
    );
    expect(achados.map((c) => c.ponto.nome), ['Lab Club', 'Aloka']);
  });

  test('swing, strip, boliche, praia e sorvete têm tipo próprio', () async {
    final elementos = [
      lugar(1, {'amenity': 'nightclub', 'name': 'Balada'}),
      lugar(2, {'amenity': 'swingerclub', 'name': 'Enigma'}),
      lugar(3, {'amenity': 'stripclub', 'name': 'Zeus'}),
      lugar(4, {'leisure': 'bowling_alley', 'name': 'Strike'}),
      {
        ...lugar(5, {}),
        'tags': {'natural': 'beach', 'name': 'Ipanema'},
      },
      lugar(6, {'amenity': 'ice_cream', 'name': 'Gelo'}),
      lugar(7, {'amenity': 'cafe', 'name': 'Mix', 'cuisine': 'tea;ice_cream'}),
      lugar(8, {'amenity': 'cafe', 'name': 'Café'}),
    ];
    for (final (tipo, palavra, nomes) in [
      (TipoEtapa.swing, 'casa de swing', ['Enigma']),
      (TipoEtapa.strip, 'strip club', ['Zeus']),
      (TipoEtapa.boliche, 'bowling alley', ['Strike']),
      (TipoEtapa.praia, 'praia', ['Ipanema']),
      (TipoEtapa.sorveteria, 'ice cream', ['Gelo', 'Mix']),
    ]) {
      final achados = await achar(
        Etapa(tipo: tipo, chegada: hora, minutos: 60, palavras: [palavra]),
        elementos,
      );
      expect(achados.map((c) => c.ponto.nome), nomes);
      expect(achados.every((c) => c.combina), isTrue, reason: tipo.name);
    }
  });

  test('mirante vale pela marca, mesmo sem a palavra no nome', () async {
    final achados = await achar(
      Etapa(
        tipo: TipoEtapa.turismo,
        chegada: hora,
        minutos: 60,
        palavras: const ['mirante', 'viewpoint'],
      ),
      [
        lugar(1, {'tourism': 'attraction', 'name': 'Escada'}),
        lugar(2, {'tourism': 'viewpoint', 'name': 'Pico'}),
      ],
    );
    expect(achados.map((c) => c.combina), [true, false]);
    expect(achados.first.ponto.nome, 'Pico');
  });

  test('passeio: o famoso vem antes do que só está mais perto', () async {
    final nomes = {for (final l in 'en es fr de'.split(' ')) 'name:$l': 'x'};
    final famoso = {...nomes, 'wikipedia': 'pt:X'};
    final achados = await achar(
      Etapa(tipo: TipoEtapa.turismo, chegada: hora, minutos: 60),
      [
        lugar(1, {'tourism': 'attraction', 'name': 'Prédio'}),
        lugar(2, {'tourism': 'artwork', 'name': 'Estátua', ...nomes}),
        lugar(30, {
          'tourism': 'attraction',
          'name': 'Cristo',
          'wikidata': 'Q1',
          ...famoso,
        }),
        lugar(31, {
          'tourism': 'attraction',
          'name': 'Cristo (terreno)',
          'wikidata': 'Q1',
        }),
        lugar(32, {'tourism': 'artwork', 'name': 'Escadaria', ...famoso}),
      ],
    );
    expect(achados.map((c) => c.ponto.nome), ['Cristo', 'Escadaria', 'Prédio']);
    expect(achados.map((c) => c.detalhe), [
      'muito conhecido',
      'muito conhecido',
      '',
    ]);
  });

  test('zoológico, parque de diversões e mercado têm tipo próprio', () async {
    final elementos = [
      lugar(1, {'tourism': 'attraction', 'name': 'Prédio'}),
      lugar(2, {'tourism': 'zoo', 'name': 'Bio Parque'}),
      lugar(3, {'tourism': 'aquarium', 'name': 'AquaRio'}),
      lugar(4, {'tourism': 'theme_park', 'name': 'Mônica'}),
      lugar(5, {'amenity': 'marketplace', 'name': 'Mercadão'}),
      lugar(6, {'amenity': 'marketplace', 'name': 'Supermarket'}),
    ];
    for (final (tipo, palavras, nomes) in [
      (TipoEtapa.animais, ['zoologico'], ['Bio Parque', 'AquaRio']),
      (TipoEtapa.diversoes, ['parque de diversões'], ['Mônica']),
      (TipoEtapa.mercado, ['mercado municipal', 'feira'], ['Mercadão']),
    ]) {
      final achados = await achar(
        Etapa(tipo: tipo, chegada: hora, minutos: 60, palavras: palavras),
        elementos,
      );
      expect(achados.map((c) => c.ponto.nome), nomes);
      expect(achados.every((c) => c.combina), isTrue, reason: tipo.name);
    }
  });

  test('museu interativo procura ciência; palavra vaga não filtra', () async {
    Etapa pedir(TipoEtapa tipo, List<String> palavras) =>
        Etapa(tipo: tipo, chegada: hora, minutos: 60, palavras: palavras);
    final museus = await achar(
      pedir(TipoEtapa.museu, ['interactive', 'children']),
      [
        lugar(1, {'tourism': 'museum', 'name': 'Museu de Arte'}),
        lugar(9, {'tourism': 'museum', 'name': 'Museu de Ciência'}),
      ],
    );
    expect(museus.map((c) => c.combina), [true, false]);
    expect(museus.first.ponto.nome, 'Museu de Ciência');

    final comida = await achar(
      pedir(TipoEtapa.restaurante, ['confortável', 'family']),
      [
        lugar(1, {'name': 'VIP Buffet Infantil'}),
        lugar(2, {'name': 'Cantina'}),
      ],
    );
    expect(comida.single.ponto.nome, 'Cantina');
    expect(comida.single.combina, isTrue);
  });

  test('ponto turístico: museu famoso conta, e "arte" não filtra', () async {
    final achados = await achar(
      Etapa(
        tipo: TipoEtapa.turismo,
        chegada: hora,
        minutos: 60,
        palavras: const ['MASP', 'arte'],
      ),
      [
        lugar(1, {'tourism': 'attraction', 'name': 'Praça das Artes'}),
        lugar(2, {'tourism': 'museum', 'name': 'Museu do Bairro'}),
        lugar(3, {
          'tourism': 'museum',
          'name': 'Museu de Arte de São Paulo',
          'short_name': 'MASP',
          'wikipedia': 'pt:MASP',
          'name:en': 'x',
          'name:fr': 'x',
        }),
      ],
    );
    expect(achados.map((c) => c.combina), [true, false]);
    expect(achados.first.ponto.nome, 'Museu de Arte de São Paulo');
  });
}
