import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/textos.dart';

import '../../../apoio/falsos.dart';

/// Horário de São Paulo; 27/12/2026 é domingo e são 20h30 lá.
Horario _horario(List<(int dia, double abre, double fecha)> periodos) =>
    Horario(
      fusoMinutos: -180,
      periodos: [
        for (final (dia, abre, fecha) in periodos)
          Periodo(
            dia: dia,
            abre: (abre * 60).round(),
            fecha: (fecha * 60).round(),
          ),
      ],
    );

void main() {
  test('situação diz até quando ou a partir de quando', () {
    String s(Horario? h) => situacaoEscrita(h, noiteDeDomingo);
    expect(s(null), 'Horário não informado');
    expect(s(_horario([(7, 18, 23.5)])), 'Aberto até 23:30');
    expect(s(_horario([(7, 22, 2)])), 'Fechado, abre hoje às 22:00');
    expect(s(_horario([(1, 9, 12)])), 'Fechado, abre amanhã às 9:00');
    expect(s(_horario([(5, 9, 12)])), 'Fechado, abre sexta às 9:00');
    expect(s(_horario([])), 'Fechado');
    expect(
      s(_horario([for (var d = 1; d <= 7; d++) (d, 0, 0)])),
      'Aberto 24 horas',
    );
  });

  test('horário de hoje segue o dia do lugar', () {
    String h(Horario horario) => horarioDeHoje(horario, noiteDeDomingo);
    expect(
      h(_horario([(7, 19, 23), (7, 12, 15), (1, 8, 9)])),
      '12:00 às 15:00 e 19:00 às 23:00',
    );
    expect(h(_horario([(1, 8, 9)])), 'Hoje não abre');
    expect(h(_horario([(7, 0, 24)])), '24 horas');
    // Em Tóquio já é segunda
    expect(
      h(
        const Horario(
          fusoMinutos: 540,
          periodos: [Periodo(dia: 1, abre: 480, fecha: 540)],
        ),
      ),
      '8:00 às 9:00',
    );
  });

  test('distância falada no singular e no plural', () {
    const lugar = PontoInteresse(
      id: 'a',
      nome: 'A',
      categoria: Categoria.bar,
      local: ondeEstou,
    );
    String f(double metros) => lugarFalado(lugar, metros, noiteDeDomingo);
    expect(f(1000), contains('a 1 quilômetro,'));
    expect(f(2000), contains('a 2 quilômetros,'));
  });
}
