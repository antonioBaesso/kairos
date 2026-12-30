import 'package:server/application/buscar_pontos.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/temas_osm.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

import 'apoio_planejar.dart';

const _area = Area(centro: casa, raioMetros: 3000);

final class _Fixa implements FontePontos {
  const _Fixa(this.pontos);

  final List<Ponto> pontos;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const [];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async => Ok(pontos);
}

final class _Parado implements Relogio {
  const _Parado();

  @override
  DateTime agora() => as(13);
}

void main() {
  test('o tema diz mais que a categoria', () {
    expect(temasOsm({'amenity': 'theatre'}), ['teatro']);
    expect(temasOsm({'tourism': 'museum', 'amenity': 'cinema'}), ['museu']);
    expect(temasOsm({'amenity': 'bar'}), isEmpty);
  });

  test('a fama vai de 0 a 5, e só conta com artigo na Wikipédia', () {
    expect(famaOsm({'name:en': 'x'}), 0);
    expect(famaOsm({'wikipedia': 'pt:Teatro'}), 1);
    expect(
      famaOsm({
        'wikipedia': 'pt:Teatro Municipal',
        'name:en': 'x',
        'name:es': 'x',
      }),
      3,
    );
    expect(
      famaOsm({
        'wikipedia': 'pt:Cristo',
        for (var i = 0; i < 20; i++) 'name:$i': 'x',
      }),
      5,
    );
  });

  test('da cozinha, só o que parece valor de marca, sem repetir', () {
    expect(
      temasOsm({
        'amenity': 'restaurant',
        'cuisine': 'Japanese; sushi;japanese;<b>oi</b>;x',
      }),
      ['japanese', 'sushi'],
    );
  });

  test('a consulta do mapa traz teatros', () {
    expect(consultaOverpass(_area), contains('theatre|arts_centre'));
  });

  test('os pontos turísticos não escondem o teatro', () async {
    Ponto ponto(int i, List<String> temas) => Ponto(
      id: '$i',
      nome: '$i',
      categoria: Categoria.turismo,
      local: Coordenada(casa.lat + i / 10000, casa.lng),
      temas: temas,
    );
    final r = await BuscarPontos(
      fonte: _Fixa([
        ponto(1, ['atracao']),
        ponto(2, ['atracao']),
        ponto(3, ['teatro']),
      ]),
      relogio: const _Parado(),
      maximoPorCategoria: 1,
    )(_area, {Categoria.turismo});
    final achados = (r as Ok<PontosEncontrados>).valor.pontos;
    expect(achados.map((p) => p.ponto.id), ['1', '3']);
  });
}
