import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/widgets/surgir.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/bolhas/crescimento.dart';
import 'package:kairos/features/mapa/presentation/widgets/onda_do_centro.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

PontoInteresse _bar(Horario? horario) => PontoInteresse(
  id: 'bar',
  nome: 'Bar',
  categoria: Categoria.bar,
  local: Coordenada(ondeEstou.lat + 0.008, ondeEstou.lng),
  horario: horario,
);

void main() {
  Widget crescer(double diametro, {bool parado = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: parado),
    child: Center(
      child: SizedBox(
        width: 200,
        height: 200,
        child: Crescimento(
          diametro: diametro,
          altura: 200,
          ordem: 2,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox.square(dimension: diametro, key: const Key('b')),
          ),
        ),
      ),
    ),
  );
  Rect bolha(WidgetTester tester) => tester.getRect(find.byKey(const Key('b')));

  testWidgets('a bolha brota e termina no tamanho certo, sem sair do centro', (
    tester,
  ) async {
    await tester.pumpWidget(crescer(100));
    expect(bolha(tester).width, closeTo(40, 1));
    final centro = bolha(tester).center;
    var maior = 0.0;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (bolha(tester).width > maior) maior = bolha(tester).width;
      expect((bolha(tester).center - centro).distance, lessThan(0.1));
    }
    await tester.pumpAndSettle();
    expect(bolha(tester).width, closeTo(100, 0.01));
    // Passa um pouco do tamanho, mas não chega na vizinha
    expect(maior, inInclusiveRange(100, 112));
  });

  testWidgets('ao mudar de tamanho, parte do que estava na tela', (
    tester,
  ) async {
    await tester.pumpWidget(crescer(100));
    await tester.pumpAndSettle();
    await tester.pumpWidget(crescer(60));
    expect(bolha(tester).width, closeTo(100, 0.5));
    await tester.pump(const Duration(milliseconds: 240));
    expect(bolha(tester).width, inExclusiveRange(61, 99));
    await tester.pumpAndSettle();
    expect(bolha(tester).width, closeTo(60, 0.01));
  });

  testWidgets('com "reduzir movimento", nada brota nem cresce aos poucos', (
    tester,
  ) async {
    await tester.pumpWidget(crescer(100, parado: true));
    expect(bolha(tester).width, 100);
    await tester.pumpWidget(crescer(60, parado: true));
    expect(bolha(tester).width, 60);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              OndaDoCentro(cor: Color(0xFF000000)),
              Surgir(ordem: 3, child: SizedBox(key: Key('s'))),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
  });

  testWidgets('quando o lugar fecha, a bolha dele diminui no mapa', (
    tester,
  ) async {
    final relogio = RelogioParado(noiteDeDomingo);
    // Às 23h30 está aberto; fecha às 23h45
    final horario = Horario(
      fusoMinutos: 0,
      periodos: [
        for (var d = 1; d <= 7; d++)
          Periodo(dia: d, abre: 20 * 60, fecha: 23 * 60 + 45),
      ],
    );
    await abrirApp(
      tester,
      relogioDoTeste: relogio,
      lugares: LugaresFalsos([_bar(horario)]),
    );
    final aberto = tester.getSize(find.byType(BolhaLugar)).width;
    relogio.hora = noiteDeDomingo.add(const Duration(minutes: 20));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    final fechado = tester.getSize(find.byType(BolhaLugar)).width;
    expect(fechado, lessThan(aberto - 10));
    expect(fechado, greaterThanOrEqualTo(56));
  });
}
