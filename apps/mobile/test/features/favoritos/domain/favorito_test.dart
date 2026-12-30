import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/viagens.dart';

PontoInteresse _lugar(String nome, double lat) => PontoInteresse(
  id: 'osm-$nome',
  nome: nome,
  categoria: Categoria.bar,
  local: Coordenada(lat, 0),
);

void main() {
  test('a fonte faz parte da identidade, e o de demonstração não é o real', () {
    final l = _lugar('n1', 0);
    expect(chaveDoLugar(l, ficticio: false), (fonte: 'osm', id: 'osm-n1'));
    expect(
      chaveDoLugar(l, ficticio: true),
      isNot(chaveDoLugar(l, ficticio: false)),
    );
    const semFonte = PontoInteresse(
      id: '-x',
      nome: 'x',
      categoria: Categoria.bar,
      local: ondeEstou,
    );
    expect(chaveDoLugar(semFonte, ficticio: false).fonte, 'outra');
  });

  test('guarda só o que não envelhece, com a marca adulto', () {
    final p = Favorito(enseada, ficticio: true).ponto;
    expect(p.horario, isNull);
    expect(
      (p.nome, p.categoria, p.endereco, p.local, p.foto),
      (
        enseada.nome,
        enseada.categoria,
        enseada.endereco,
        enseada.local,
        enseada.foto,
      ),
    );
    expect(clubeAdulto.ponto.adulto, isTrue);
  });

  List<String> nomes(
    List<Favorito> favoritos, {
    bool adultos = false,
    bool demonstracao = false,
    Coordenada? centro,
  }) => [
    for (final f in favoritosVisiveis(
      favoritos,
      filtro: FiltroLugares(adultos: adultos),
      demonstracao: demonstracao,
      centro: centro,
    ))
      f.ponto.nome,
  ];

  test('por distância com localização; sem ela, por nome sem acento', () {
    final favoritos = [
      for (final (nome, lat) in const [
        ('Zeca', 1.0),
        ('Átomo', 3.0),
        ('Bar', 2.0),
        ('Alfa', 1.0),
      ])
        Favorito(_lugar(nome, lat), ficticio: false),
    ];
    expect(nomes(favoritos), ['Alfa', 'Átomo', 'Bar', 'Zeca']);
    expect(nomes(favoritos, centro: const Coordenada(0, 0)), [
      'Alfa',
      'Zeca',
      'Bar',
      'Átomo',
    ]);
  });

  test('esconde o adulto e não mistura demonstração com real', () {
    final favoritos = [
      clubeAdulto,
      enseadaFavorita,
      Favorito(_lugar('Real', 0), ficticio: false),
    ];
    expect(nomes(favoritos), ['Real']);
    expect(nomes(favoritos, demonstracao: true), ['Bar da Enseada']);
    expect(nomes(favoritos, demonstracao: true, adultos: true), [
      'Bar da Enseada',
      'Clube Reservado',
    ]);
  });
}
