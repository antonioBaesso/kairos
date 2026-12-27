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
    // 24 horas de domingo a terça: o prazo diz o dia
    expect(
      s(
        _horario([
          for (final d in [7, 1, 2]) (d, 0, 0),
        ]),
      ),
      'Aberto até quarta às 0:00',
    );
    expect(s(_horario([])), 'Fechado');
    expect(
      s(_horario([for (var d = 1; d <= 7; d++) (d, 0, 0)])),
      'Aberto 24 horas',
    );
  });

  test('fim distante mostra o dia ou a data', () {
    String ate(Duration d) =>
        ateQuando(noiteDeDomingo.add(d), noiteDeDomingo, -180);
    expect(ate(const Duration(hours: 5)), '1:30');
    expect(ate(const Duration(hours: 24)), 'amanhã às 20:30');
    expect(ate(const Duration(days: 6)), 'sábado às 20:30');
    expect(ate(const Duration(days: 20)), '16/01 às 20:30');
  });

  test('horário de hoje segue o dia do lugar', () {
    String h(Horario horario) => horarioDeHoje(horario, noiteDeDomingo);
    expect(
      h(_horario([(7, 19, 23), (7, 12, 15), (1, 8, 9)])),
      '12:00 às 15:00 e 19:00 às 23:00',
    );
    expect(h(_horario([(1, 8, 9)])), 'Hoje não abre');
    expect(h(_horario([(7, 0, 24)])), '24 horas');
    // Abriu sábado às 23h30 e vai até domingo às 23h
    expect(h(_horario([(6, 23.5, 23)])), 'desde ontem, 23:30 às 23:00');
    // Já fechou: ontem não conta mais
    expect(h(_horario([(6, 22, 4)])), 'Hoje não abre');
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
