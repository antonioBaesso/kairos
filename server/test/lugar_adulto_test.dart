import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/lugar_adulto.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:server/http/json_pontos.dart';
import 'package:test/test.dart';

void main() {
  test('reconhece pelo tipo, pela idade do cinema e pelo nome', () {
    for (final marcas in [
      {'amenity': 'stripclub', 'name': 'Zeus Club'},
      {'amenity': 'swingerclub', 'name': 'Inner Club'},
      {'amenity': 'cinema', 'name': 'Le Salon', 'cinema': 'erotic'},
      {'amenity': 'cinema', 'name': 'Cine República', 'min_age': '18'},
      {'amenity': 'cinema', 'name': 'Cine Hot'},
      {'amenity': 'nightclub', 'name': 'Sex Palace'},
      {'leisure': 'sauna', 'name': 'Sauna', 'min_age': '18'},
      {'leisure': 'sauna', 'name': 'Sauna', 'lgbtq': 'only'},
      {'tourism': 'hotel', 'name': 'Hotel', 'sauna': 'yes', 'lgbtq': 'only'},
    ]) {
      expect(lugarAdulto(marcas), isTrue, reason: '$marcas');
    }
    for (final marcas in [
      {'amenity': 'bar', 'name': 'Bourbon Street', 'min_age': '18'},
      {'amenity': 'bar', 'name': 'Sextou'},
      {'amenity': 'bar', 'name': 'Hot Dog Bar'},
      {'amenity': 'cinema', 'name': 'Reserva Cultural', 'min_age': '12'},
      {'tourism': 'museum', 'name': 'Sex Museum'},
      {'amenity': 'bar'},
      {'leisure': 'sauna', 'name': 'Sauna Xingu'},
      {
        'amenity': 'nightclub',
        'name': 'Aloka',
        'sauna': 'yes',
        'lgbtq': 'primary',
      },
    ]) {
      expect(lugarAdulto(marcas), isFalse, reason: '$marcas');
    }
  });

  test('vai marcado para o app, como balada e sem foto', () async {
    final fonte = FonteOpenStreetMap(
      cliente: MockClient(
        (p) async => http.Response(
          jsonEncode(
            p.url.host == 'overpass-api.de'
                ? {
                    'elements': [
                      {
                        'type': 'node',
                        'id': 1,
                        'lat': -23.56,
                        'lon': -46.66,
                        'tags': {
                          'amenity': 'stripclub',
                          'name': 'Zeus',
                          'wikimedia_commons': 'File:a.jpg',
                        },
                      },
                    ],
                  }
                : {
                    'results': {'bindings': <Object>[]},
                  },
          ),
          200,
        ),
      ),
      relogio: const RelogioSistema(),
      registrar: (_) {},
    );
    const area = Area(centro: Coordenada(-23.56, -46.66), raioMetros: 1000);
    final ponto = (await fonte.buscar(area) as Ok<List<Ponto>>).valor.single;
    expect(ponto.categoria, Categoria.balada);
    final json = pontoParaJson(
      PontoAgora(ponto.comProgramacao([]), aberto: null),
    );
    expect(json['adulto'], isTrue);
    expect(json['foto'], isNull);
  });
}
