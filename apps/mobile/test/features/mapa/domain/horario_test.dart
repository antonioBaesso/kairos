import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/horario.dart';

void main() {
  // Hora de São Paulo escrita como UTC-3
  DateTime sp(int dia, int hora, [int minuto = 0]) =>
      DateTime.utc(2026, 12, dia, hora + 3, minuto);

  Horario horario(List<Periodo> p) => Horario(fusoMinutos: -180, periodos: p);

  // 25/12/2026 é uma sexta-feira
  final sexta = horario(const [
    Periodo(dia: DateTime.friday, abre: 22 * 60, fecha: 4 * 60),
  ]);

  test('período que passa da meia-noite', () {
    expect(sexta.situacaoEm(sp(25, 21, 59)), Fechado(abreEm: sp(25, 22)));
    expect(sexta.situacaoEm(sp(25, 22)), Aberto(ate: sp(26, 4)));
    expect(sexta.situacaoEm(sp(26, 3, 59)), Aberto(ate: sp(26, 4)));
    expect(sexta.situacaoEm(sp(26, 4)), Fechado(abreEm: sp(32, 22)));
  });

  test('a virada de domingo para segunda usa o período de domingo', () {
    final domingo = horario(const [
      Periodo(dia: DateTime.sunday, abre: 20 * 60, fecha: 2 * 60),
    ]);
    expect(domingo.situacaoEm(sp(28, 1)), Aberto(ate: sp(28, 2)));
  });

  test('depois do único período da semana, só reabre em sete dias', () {
    final manha = horario(const [
      Periodo(dia: DateTime.friday, abre: 8 * 60, fecha: 12 * 60),
    ]);
    expect(manha.situacaoEm(sp(25, 13)), Fechado(abreEm: sp(32, 8)));
  });

  test('fechar à meia-noite vale até o fim do dia', () {
    final bar = horario(const [
      Periodo(dia: DateTime.friday, abre: 17 * 60, fecha: 0),
    ]);
    expect(bar.situacaoEm(sp(25, 23, 59)), Aberto(ate: sp(26, 0)));
    expect(bar.situacaoEm(sp(26, 0)), isA<Fechado>());
  });

  test('períodos emendados contam como um só', () {
    final emendado = horario(const [
      Periodo(dia: DateTime.friday, abre: 18 * 60, fecha: 0),
      Periodo(dia: DateTime.saturday, abre: 0, fecha: 3 * 60),
    ]);
    expect(emendado.situacaoEm(sp(25, 19)), Aberto(ate: sp(26, 3)));
  });

  test('intervalo no meio do dia', () {
    final almoco = horario(const [
      Periodo(dia: DateTime.friday, abre: 12 * 60, fecha: 15 * 60),
      Periodo(dia: DateTime.friday, abre: 19 * 60, fecha: 23 * 60),
    ]);
    expect(almoco.situacaoEm(sp(25, 16)), Fechado(abreEm: sp(25, 19)));
  });

  test('aberto o tempo todo não tem hora de fechar', () {
    final sempre = horario([
      for (var dia = 1; dia <= 7; dia++) Periodo(dia: dia, abre: 0, fecha: 0),
    ]);
    expect(sempre.situacaoEm(sp(25, 3)), const Aberto());
  });

  test('sem períodos fica fechado, sem previsão', () {
    expect(horario(const []).situacaoEm(sp(25, 12)), const Fechado());
  });

  test('vale a hora do lugar, não a do aparelho', () {
    const lisboa = Horario(
      fusoMinutos: 0,
      periodos: [Periodo(dia: DateTime.friday, abre: 9 * 60, fecha: 18 * 60)],
    );
    // 7h em São Paulo são 10h em Lisboa
    expect(lisboa.situacaoEm(sp(25, 7)), isA<Aberto>());
  });
}
