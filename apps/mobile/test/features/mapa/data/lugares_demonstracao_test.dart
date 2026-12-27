import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';

import '../../../apoio/falsos.dart';

void main() {
  const rio = Coordenada(-22.9511, -43.1809);
  const lisboa = Coordenada(38.7139, -9.1394);
  late RelogioParado relogio;
  late LugaresDemonstracao fonte;

  setUp(() {
    relogio = RelogioParado(noiteDeDomingo);
    fonte = LugaresDemonstracao(relogio);
  });

  Future<LugaresProximos> buscar(Coordenada c) async =>
      (await fonte.buscar(c) as Ok<LugaresProximos>).valor;

  test('acompanhando, avisa quando o dia muda a programação', () {
    fakeAsync((async) {
      final recebidas = <NovidadeLugares>[];
      final escuta =
          LugaresDemonstracao(
                RelogioDoTeste(
                  // 23h59 em São Paulo
                  DateTime.utc(2026, 12, 28, 2, 59),
                  () => async.elapsed,
                ),
              )
              .acompanhar(ondeEstou)
              .listen((r) => recebidas.add((r as Ok<NovidadeLugares>).valor));
      async.elapse(const Duration(seconds: 45));
      expect(recebidas.first, isA<ListaCompleta>());
      expect(recebidas.skip(1), everyElement(isA<NadaMudou>()));
      expect(recebidas, hasLength(4));
      async.elapse(const Duration(seconds: 15));
      expect(recebidas.last, isA<ListaCompleta>());

      escuta.cancel();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('sempre se identifica como demonstração', () async {
    for (final c in [ondeEstou, rio, lisboa]) {
      expect((await buscar(c)).demonstracao, isTrue);
    }
  });

  test('São Paulo e Rio têm lugares próprios', () async {
    expect(
      (await buscar(ondeEstou)).lugares.map((l) => l.nome),
      containsAll(['Bar do Pátio', 'Casa Manjericão', 'Subsolo']),
    );
    expect((await buscar(rio)).lugares.map((l) => l.nome), [
      'Bar da Enseada',
      'Mesa da Praia',
    ]);
  });

  test('em outro ponto do mundo há exemplos, sem endereço real', () async {
    final l = await buscar(lisboa);
    expect(l.lugares, hasLength(5));
    for (final p in l.lugares) {
      expect(lisboa.distanciaAte(p.local), lessThan(3000));
      expect(p.endereco, 'Endereço de exemplo');
      expect(p.horario!.fusoMinutos, -60);
    }

    // Andar um pouco não arrasta os lugares junto
    const adiante = Coordenada(38.7200, -9.1300);
    expect((await buscar(adiante)).lugares, l.lugares);
  });

  test('o evento da noite vale até a madrugada seguinte', () async {
    relogio.hora = DateTime.utc(2026, 12, 28, 5); // 2h de segunda em SP
    final lugares = (await buscar(ondeEstou)).lugares;
    final subsolo = lugares.firstWhere((l) => l.nome == 'Subsolo');
    expect(subsolo.programacao.single.aconteceEm(relogio.hora), isTrue);
    expect(subsolo.horario!.situacaoEm(relogio.hora), isA<Aberto>());
  });

  test('toda foto de exemplo existe no app', () async {
    final fotos = [
      for (final c in [ondeEstou, rio])
        for (final l in (await buscar(c)).lugares) ?l.foto,
    ];
    expect(fotos, isNotEmpty);
    for (final f in fotos) {
      expect(File('assets/exemplos/${f.path}.jpg').existsSync(), isTrue);
    }
  });
}
