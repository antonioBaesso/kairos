import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/relogio.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:test/test.dart';

import '../bin/fontes.dart';

const _osm = 'overpass-api.de';
const _fotos = 'query.wikidata.org';
const _eventos = 'app.ticketmaster.com';

void main() {
  /// A fonte que o servidor monta e os endereços que ela procura.
  Future<(FontePontos, Set<String>)> ligar(Map<String, String> ambiente) async {
    final procurados = <String>{};
    final fonte = criarFonte(
      ambiente,
      MockClient((p) async {
        procurados.add(p.url.host);
        return http.Response('', HttpStatus.serviceUnavailable);
      }),
      const RelogioSistema(),
      (_) {},
    );
    await fonte.buscar(
      const Area(centro: Coordenada(-23.56, -46.66), raioMetros: 3000),
    );
    return (fonte, procurados);
  }

  for (final (nome, ambiente) in const [
    ('sem chave', <String, String>{}),
    ('com a chave vazia', {'TICKETMASTER_API_KEY': '  '}),
  ]) {
    test('$nome, só o OpenStreetMap', () async {
      final (fonte, procurados) = await ligar(ambiente);
      expect(procurados, {_osm, _fotos});
      expect(fonte.atribuicoes, [
        contains('OpenStreetMap'),
        contains('Wikimedia Commons'),
      ]);
      expect(fonte.demonstracao, isFalse);
    });
  }

  test('com a chave, liga também os eventos', () async {
    final (fonte, procurados) = await ligar({'TICKETMASTER_API_KEY': 'x'});
    expect(procurados, {_osm, _fotos, _eventos});
    expect(fonte.atribuicoes, contains(contains('Ticketmaster')));
  });

  test('DEMO=true usa os exemplos e não procura fonte nenhuma', () async {
    final (fonte, procurados) = await ligar({
      'DEMO': 'true',
      'TICKETMASTER_API_KEY': 'x',
    });
    expect(procurados, isEmpty);
    expect(fonte.demonstracao, isTrue);
  });
}
