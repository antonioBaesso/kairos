import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/layout_bolhas.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

const _centro = Coordenada(-23.5614, -46.6559);
final _agora = DateTime.utc(2026, 12, 27, 15);
const _tela = QuadroMapa(
  largura: 390,
  altura: 640,
  origem: Point(195, 320),
  metrosPorPixel: 6,
);

final _sempre = Horario(
  fusoMinutos: 0,
  periodos: [for (var d = 1; d <= 7; d++) Periodo(dia: d, abre: 0, fecha: 0)],
);
const _nunca = Horario(fusoMinutos: 0, periodos: []);

/// Lugar a [metros] do centro, na direção [graus].
PontoInteresse _lugar(
  String id,
  double metros,
  double graus, [
  Horario? horario,
  bool comFoto = false,
]) {
  final rad = graus * pi / 180;
  final dLat = metros * cos(rad) / 111195;
  final dLng = metros * sin(rad) / (111195 * cos(_centro.lat * pi / 180));
  return PontoInteresse(
    id: id,
    nome: id,
    categoria: Categoria.bar,
    local: Coordenada(_centro.lat + dLat, _centro.lng + dLng),
    horario: horario,
    foto: comFoto ? Uri.parse('demo:bar') : null,
  );
}

LayoutBolhas _calcular(List<PontoInteresse> lugares, [QuadroMapa q = _tela]) =>
    calcularLayout(lugares, centro: _centro, agora: _agora, quadro: q);

/// Diferença entre a direção na tela e a geográfica, em graus.
double _desvio(Bolha b, [QuadroMapa q = _tela]) {
  final d = b.posicao - q.origem;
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
        // O nome e a distância ficam embaixo e também ocupam espaço
        greaterThanOrEqualTo((da + db) / 2 + _tela.alturaRotulo),
        reason: motivo,
      );
    }
  }
}

/// Se [longe] aparece atrás de [perto], ele precisa estar mais afastado.
void _ordemNaReta(Bolha perto, Bolha longe, QuadroMapa q, String motivo) {
  final a = perto.posicao - q.origem, b = longe.posicao - q.origem;
  final r = b.magnitude;
  final aoLongo = (a.x * b.x + a.y * b.y) / r;
  final aoLado = (a.x * b.y - a.y * b.x).abs() / r;
  if (aoLongo > 0 && aoLado < perto.diametro / 2) {
    expect(r, greaterThan(aoLongo), reason: motivo);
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
    expect(
      _calcular([_lugar('aqui', 0, 0, _sempre)]).bolhas.single.diametro,
      112,
    );
    expect(l.grupo, isNull);
  });

  test('à mesma distância: aberto > sem horário > fechado, e nunca some', () {
    double tamanho(double metros, Horario? horario) =>
        _calcular([_lugar('a', metros, 90, horario)]).bolhas.single.diametro;

    for (final metros in [100.0, 900.0, 2000.0]) {
      expect(tamanho(metros, _sempre), greaterThan(tamanho(metros, null)));
      expect(tamanho(metros, null), greaterThan(tamanho(metros, _nunca)));
      expect(tamanho(metros, _nunca), greaterThan(56));
    }
    // Perto e fechado perde para um pouco mais longe e aberto
    expect(tamanho(900, _sempre), greaterThan(tamanho(100, _nunca)));
    expect(tamanho(5000, _nunca), 56);
    expect(tamanho(5000, _sempre), 56);
  });

  group('foto', () {
    // Doze lugares lado a lado: não cabem todos
    List<PontoInteresse> vizinhos({required bool longeTemFoto}) => [
      for (var i = 0; i < 12; i++) _lugar('p$i', 300 + i * 10, i * 30),
      _lugar('foto', 1000, 45, null, longeTemFoto),
    ];

    test('ganha a vaga de quem está um pouco mais perto', () {
      bool virouBolha(bool comFoto) =>
          _calcular(vizinhos(longeTemFoto: comFoto)).bolhas
              .any((b) => b.lugar.id == 'foto');
      expect(virouBolha(false), isFalse);
      expect(virouBolha(true), isTrue);
    });

    test('não tira do mapa quem está bem mais perto', () {
      final l = _calcular([
        _lugar('aqui', 50, 0),
        for (var i = 0; i < 20; i++) _lugar('f$i', 2500, i * 18, null, true),
      ]);
      expect(l.grupo, isNotNull);
      expect(l.bolhas.first.lugar.id, 'aqui');
    });

    test('na mesma direção, quem está mais longe continua atrás', () {
      final l = _calcular([
        _lugar('perto', 500, 0),
        _lugar('foto', 700, 0, null, true),
      ]);
      expect(l.bolhas.map((b) => b.lugar.id), ['perto', 'foto']);
      _ordemNaReta(l.bolhas.first, l.bolhas.last, _tela, 'mesma reta');
      _semSobreposicao(l);
    });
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

  test('sem espaço para se afastar, o mais distante vai para o grupo', () {
    final l = _calcular([_lugar('b', 2900, 0), _lugar('a', 1500, 0)]);

    expect(l.bolhas.single.lugar.id, 'a');
    expect(l.grupo!.lugares.single.id, 'b');
    _semSobreposicao(l);
  });

  test('o grupo lista do mais perto ao mais longe', () {
    final lugares = [
      for (var i = 0; i < 20; i++) _lugar('p$i', 3000 - i * 100, i * 18.0),
    ];
    final d = [
      for (final p in _calcular(lugares).grupo!.lugares)
        _centro.distanciaAte(p.local),
    ];
    expect(d.length, greaterThan(2));
    expect(d, [...d]..sort());
  });

  test('olhando para outro ponto, o grupo segue a distância da pessoa', () {
    final lugares = [
      for (var i = 0; i < 20; i++) _lugar('p$i', 200 + i * 100, 0),
    ];
    final grupo = calcularLayout(
      lugares,
      centro: _centro,
      agora: _agora,
      partida: _lugar('longe', 2500, 0).local,
      quadro: _tela,
    ).grupo!;
    final d = [for (final p in grupo.lugares) _centro.distanciaAte(p.local)];
    expect(d.length, greaterThan(2));
    expect(d, [...d]..sort());
  });

  test('se nem o grupo cabe, a bolha entra nele, na ordem de distância', () {
    const estreita = QuadroMapa(
      largura: 150,
      altura: 240,
      origem: Point(75, 120),
      metrosPorPixel: 6,
    );
    final l = _calcular([_lugar('b', 3100, 0), _lugar('a', 3000, 0)], estreita);
    expect(l.bolhas, isEmpty);
    expect(l.grupo!.lugares.map((p) => p.id), ['a', 'b']);
  });

  test('com outro ponto de partida, o tamanho ainda é pela pessoa', () {
    // Olhando para 2 km ao norte: "a" está mais longe do meio da tela
    final partida = _lugar('p', 2000, 0).local;
    final l = calcularLayout(
      [_lugar('a', 900, 0), _lugar('b', 2500, 0)],
      centro: _centro,
      agora: _agora,
      partida: partida,
      quadro: _tela,
    );
    final a = l.bolhas.firstWhere((b) => b.lugar.id == 'a');
    final b = l.bolhas.firstWhere((b) => b.lugar.id == 'b');
    expect(a.distancia, closeTo(900, 5));
    expect(a.diametro, greaterThan(b.diametro));
    expect(a.posicao.y, greaterThan(320));
    expect(b.posicao.y, lessThan(320));
  });

  test('perto demais da borda, a origem não serve de partida', () {
    QuadroMapa com(Point<double> origem) => QuadroMapa(
      largura: 390,
      altura: 640,
      origem: origem,
      metrosPorPixel: 6,
    );
    expect(com(const Point(195, 320)).comportaOrigem, isTrue);
    expect(com(const Point(76, 320)).comportaOrigem, isTrue);
    expect(com(const Point(74, 320)).comportaOrigem, isFalse);
    expect(com(const Point(195, 547)).comportaOrigem, isFalse);
  });

  test('no mesmo ponto, quem decide é o id, não a ordem de chegada', () {
    final a = _lugar('a', 600, 45), b = _lugar('b', 600, 45);
    expect(_calcular([b, a]), _calcular([a, b]));
    expect(_calcular([b, a]).bolhas.first.lugar.id, 'a');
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
    const quadros = [
      _tela,
      QuadroMapa(
        largura: 320,
        altura: 400,
        origem: Point(160, 200),
        metrosPorPixel: 9,
      ),
      QuadroMapa(
        largura: 640,
        altura: 300,
        origem: Point(320, 150),
        metrosPorPixel: 4,
      ),
      QuadroMapa(
        largura: 390,
        altura: 640,
        origem: Point(120, 420),
        metrosPorPixel: 6,
      ),
    ];
    for (var caso = 0; caso < 200; caso++) {
      final lugares = [
        for (var i = 0, n = 1 + sorteio.nextInt(40); i < n; i++)
          _lugar(
            'c$caso-$i',
            sorteio.nextDouble() * 4000,
            sorteio.nextDouble() * 360,
            [null, _sempre, _nunca][i % 3],
            i % 5 == 0,
          ),
      ];
      final q = quadros[caso % quadros.length];
      final l = _calcular(lugares, q);
      final motivo = 'caso $caso com ${lugares.length} lugares';

      _semSobreposicao(l, motivo: motivo);
      for (final b in l.bolhas) {
        expect(_desvio(b, q), lessThan(0.5), reason: motivo);
        expect(b.diametro, inInclusiveRange(56, 112), reason: motivo);
        final raio = b.diametro / 2 - 0.001; // arredondamento
        final lado = raio + q.alturaRotulo / 2;
        expect(b.posicao.x, inInclusiveRange(lado, q.largura - lado));
        expect(
          b.posicao.y,
          inInclusiveRange(raio, q.altura - q.alturaRotulo - raio),
        );
      }
      for (final (i, perto) in l.bolhas.indexed) {
        for (final longe in l.bolhas.skip(i + 1)) {
          _ordemNaReta(perto, longe, q, motivo);
        }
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
      expect(_calcular([...lugares]..shuffle(sorteio), q), l, reason: motivo);
    }
  });

  test('as bolhas param antes do botão no canto', () {
    const canto = (centro: Point(340.0, 440.0), raio: 32.0);
    QuadroMapa com(({Point<double> centro, double raio})? obstaculo) =>
        QuadroMapa(
          largura: 380,
          altura: 480,
          origem: const Point(190, 200),
          metrosPorPixel: 5,
          obstaculo: obstaculo,
        );
    final lugares = [
      for (var i = 0; i < 12; i++) _lugar('$i', 900 + i * 60, 110 + i * 5),
    ];
    bool cobre(LayoutBolhas l) => l.bolhas.any((b) {
      final d = b.posicao - canto.centro + const Point(0, 19);
      return d.magnitude < (b.diametro + 38) / 2 + canto.raio - 0.1;
    });
    LayoutBolhas calcular(QuadroMapa q) =>
        calcularLayout(lugares, centro: _centro, agora: _agora, quadro: q);
    expect(cobre(calcular(com(null))), isTrue);
    final livre = calcular(com(canto));
    expect(cobre(livre), isFalse);
    expect(livre.bolhas, isNotEmpty);
    expect(
      livre.bolhas.length + (livre.grupo?.lugares.length ?? 0),
      lugares.length,
    );
  });
}
