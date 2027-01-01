import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/widget_inicial/domain/resumo.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  setUp(() => idiomaAtual = Idioma.portugues);

  final bar = lugarAberto('a', Categoria.bar);
  final cinema = lugarAberto('b', Categoria.cinema);
  final adulto = lugarAberto('segredo', Categoria.balada, adulto: true);
  final primeiro = marcado('1', emSaoPaulo(2026, 12, 30, 1), [bar, cinema]);
  final segundo = marcado('2', emSaoPaulo(2026, 12, 31, 20), [cinema]);

  ResumoDoWidget resumir(
    List<RoteiroAgendado> roteiros, {
    bool adultos = false,
    DateTime? agora,
  }) => ResumoDoWidget.de(
    roteiros,
    filtro: FiltroLugares(adultos: adultos),
    agora: agora ?? noiteDeDomingo,
    demonstracao: true,
  );
  List<String> ids(ResumoDoWidget r) => [for (final x in r.roteiros) x.id];

  test('escreve o formato que o Android lê', () {
    // O mesmo arquivo é lido em ResumoTest.kt
    final exemplo = File('android/app/src/test/resources/resumo.json')
        .readAsStringSync()
        .trim();
    expect(resumir([segundo, primeiro]).paraJson(), exemplo);
    final json = jsonDecode(exemplo) as Map;
    expect((json['roteiros'] as List).first, {
      'id': '1',
      'titulo': 'Bar e cinema',
      'quando': '30/12/2026, das 1:00 às 3:15',
      'parada': 'Lugar a',
      'fim': DateTime.utc(2026, 12, 30, 6, 15).millisecondsSinceEpoch,
    });
  });

  test('roteiro com lugar adulto escondido não deixa rastro', () {
    final secreto = marcado('3', emSaoPaulo(2026, 12, 29, 20), [bar, adulto]);
    final escondido = resumir([secreto, segundo]);
    expect(ids(escondido), ['2']);
    expect(escondido.paraJson(), isNot(contains('Lugar a')));
    expect(ids(resumir([secreto, segundo], adultos: true)), ['3', '2']);
  });

  test('entra o que está em andamento, sai o que terminou', () {
    expect(ids(resumir([primeiro], agora: emSaoPaulo(2026, 12, 30, 2))), ['1']);
    expect(ids(resumir([primeiro], agora: primeiro.fim)), isEmpty);
  });

  test('guarda só os 20 primeiros', () {
    final muitos = [
      for (var i = 25; i > 0; i--)
        marcado('$i', emSaoPaulo(2027, 1, i, 20), [bar]),
    ];
    expect(ids(resumir(muitos)), [for (var i = 1; i <= 20; i++) '$i']);
  });

  test('em inglês, sem português', () {
    idiomaAtual = Idioma.ingles;
    expect(
      resumir([primeiro]).paraJson(),
      contains('Dec 30, 2026, from 1:00 to 3:15'),
    );
  });

  test('o widget só leva ao mapa, aos favoritos e a um roteiro', () {
    for (final bom in ['/', '/favoritos', '/roteiros/1798606800000']) {
      expect(destinoDoWidget(bom), bom);
    }
    for (final ruim in [
      null,
      '',
      '/memoria',
      '/roteiros/',
      '/roteiros/1/x',
      '/roteiros/1\n',
      'https://exemplo.com/roteiros/1',
    ]) {
      expect(destinoDoWidget(ruim), isNull, reason: ruim);
    }
  });
}
