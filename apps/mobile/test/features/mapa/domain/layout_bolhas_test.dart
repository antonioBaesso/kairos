import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/layout_bolhas.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

const _centro = Coordenada(-23.5614, -46.6559);
const _tela = QuadroMapa(
  largura: 390,
  altura: 640,
  origem: Point(195, 320),
  metrosPorPixel: 6,
);

/// Lugar a [metros] do centro, na direção [graus].
PontoInteresse _lugar(String id, double metros, double graus) {
  final rad = graus * pi / 180;
  final dLat = metros * cos(rad) / 111195;
  final dLng = metros * sin(rad) / (111195 * cos(_centro.lat * pi / 180));
  return PontoInteresse(
    id: id,
    nome: id,
    categoria: Categoria.bar,
    local: Coordenada(_centro.lat + dLat, _centro.lng + dLng),
  );
}

LayoutBolhas _calcular(List<PontoInteresse> lugares, [QuadroMapa q = _tela]) =>
    calcularLayout(lugares, centro: _centro, quadro: q);

/// Diferença entre a direção na tela e a geográfica, em graus.
double _desvio(Bolha b) {
  final d = b.posicao - _tela.origem;
  final naTela = atan2(d.x, -d.y) * 180 / pi;
  final dif = (naTela - _centro.direcaoAte(b.lugar.local)).abs() % 360;
  return min(dif, 360 - dif);
}

void _semSobreposicao(LayoutBolhas l, {String? motivo}) {
  final circulos = [
    for (final b in l.bolhas) (b.posicao, b.diametro),
    if (l.grupo case final g?) (g.posicao, Bolha.menorDiametro),
  ];
  for (var i = 0; i < circulos.length; i++) {
    for (var j = i + 1; j < circulos.length; j++) {
      final (a, da) = circulos[i];
      final (b, db) = circulos[j];
      expect(
        a.distanceTo(b),
        greaterThanOrEqualTo((da + db) / 2),
        reason: motivo,
      );
    }
  }
}

void main() {
  test('mais perto é maior, entre 56 e 112', () {
    final l = _calcular([
      _lugar('longe', 3000, 180),
      _lugar('perto', 100, 0),
      _lugar('meio', 1000, 90),
    ]);

    expect(l.bolhas.map((b) => b.lugar.id), ['perto', 'meio', 'longe']);
    final d = [for (final b in l.bolhas) b.diametro];
    expect(d[0], greaterThan(d[1]));
    expect(d[1], greaterThan(d[2]));
    expect(d[0], lessThanOrEqualTo(112));
    expect(d[2], 56);
    expect(_calcular([_lugar('aqui', 0, 0)]).bolhas.single.diametro, 112);
    expect(l.grupo, isNull);
  });

  test('com espaço, a bolha fica no lugar exato do mapa', () {
    final b = _calcular([_lugar('a', 720, 90)]).bolhas.single;
    expect(b.posicao.x, closeTo(195 + 120, 0.5));
    expect(b.posicao.y, closeTo(320, 0.5));
  });

  test('dois lugares na mesma direção: o mais distante se afasta', () {
    final l = _calcular([_lugar('a', 700, 0), _lugar('b', 720, 0)]);

    expect(l.bolhas, hasLength(2));
    final [a, b] = l.bolhas;
    expect(b.posicao.y, lessThan(a.posicao.y));
    expect(_desvio(b), lessThan(0.5));
    _semSobreposicao(l);
  });

  test('o que não cabe vira um grupo com todos os excedentes', () {
    final lugares = [
      for (var i = 0; i < 30; i++) _lugar('p$i', 300 + i * 50, i * 37.0),
    ];
    final l = _calcular(lugares);

    expect(l.grupo, isNotNull);
    expect(l.bolhas.length + l.grupo!.lugares.length, 30);
    expect(l.grupo!.rotulo, '+${l.grupo!.lugares.length}');
    _semSobreposicao(l);
  });

  test('sem lugares não há bolhas nem grupo', () {
    final l = _calcular(const []);
    expect(l.bolhas, isEmpty);
    expect(l.grupo, isNull);
  });

  test('área pequena demais agrupa tudo sem falhar', () {
    const minuscula = QuadroMapa(
      largura: 60,
      altura: 60,
      origem: Point(30, 30),
      metrosPorPixel: 6,
    );
    final l = _calcular([_lugar('a', 100, 0), _lugar('b', 90, 9)], minuscula);
    expect(l.bolhas, isEmpty);
    expect(l.grupo!.lugares, hasLength(2));
  });

  test('200 conjuntos: sem sobreposição, na direção certa, determinístico', () {
    final sorteio = Random(20261227);
    for (var caso = 0; caso < 200; caso++) {
      final lugares = [
        for (var i = 0, n = 1 + sorteio.nextInt(40); i < n; i++)
          _lugar(
            'c$caso-$i',
            sorteio.nextDouble() * 4000,
            sorteio.nextDouble() * 360,
          ),
      ];
      final l = _calcular(lugares);
      final motivo = 'caso $caso com ${lugares.length} lugares';

      _semSobreposicao(l, motivo: motivo);
      for (final b in l.bolhas) {
        expect(_desvio(b), lessThan(0.5), reason: motivo);
        expect(b.diametro, inInclusiveRange(56, 112), reason: motivo);
        final raio = b.diametro / 2 - 0.001; // arredondamento
        expect(b.posicao.x, inInclusiveRange(raio, 390 - raio));
        expect(b.posicao.y, inInclusiveRange(raio, 640 - raio));
      }
      expect(
        {
          for (final b in l.bolhas) b.lugar.id,
          ...?l.grupo?.lugares.map((p) => p.id),
        },
        lugares.map((p) => p.id).toSet(),
        reason: motivo,
      );

      // A ordem de chegada não pode mudar o resultado
      expect(_calcular([...lugares]..shuffle(sorteio)), l, reason: motivo);
    }
  });
}
