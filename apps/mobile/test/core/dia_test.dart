import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/dia.dart';

void main() {
  test('soma e conta dias por cima de mês, ano e fevereiro', () {
    expect(somarDias((ano: 2026, mes: 12, dia: 31), 1), (
      ano: 2027,
      mes: 1,
      dia: 1,
    ));
    expect(somarDias((ano: 2028, mes: 2, dia: 28), 1), (
      ano: 2028,
      mes: 2,
      dia: 29,
    ));
    expect(somarDias((ano: 2027, mes: 2, dia: 28), 1), (
      ano: 2027,
      mes: 3,
      dia: 1,
    ));
    expect(
      diasEntre((ano: 2028, mes: 2, dia: 1), (ano: 2028, mes: 3, dia: 1)),
      29,
    );
    expect(
      diasEntre((ano: 2027, mes: 1, dia: 1), (ano: 2026, mes: 12, dia: 31)),
      -1,
    );
  });

  test('sabe que dia existe, a ordem e o dia da semana', () {
    expect(diaExiste((ano: 2028, mes: 2, dia: 29)), isTrue);
    expect(diaExiste((ano: 2027, mes: 2, dia: 29)), isFalse);
    expect(
      compararDias((ano: 2026, mes: 12, dia: 31), (ano: 2027, mes: 1, dia: 1)),
      isNegative,
    );
    expect(diaDaSemana((ano: 2026, mes: 12, dia: 27)), DateTime.sunday);
  });
}
