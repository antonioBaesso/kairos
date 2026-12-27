import 'package:server/data/horario_osm.dart';
import 'package:test/test.dart';

/// Os períodos como texto: "1 11:30-15:30".
List<String>? lido(String texto) {
  String hora(int m) =>
      '${'${m ~/ 60}'.padLeft(2, '0')}:${'${m % 60}'.padLeft(2, '0')}';
  return lerHorarioOsm(
    texto,
    -180,
  )?.periodos.map((p) => '${p.dia} ${hora(p.abre)}-${hora(p.fecha)}').toList();
}

void main() {
  for (final (texto, esperado) in [
    ('Mo-We 11:00-15:00', ['1 11:00-15:00', '2 11:00-15:00', '3 11:00-15:00']),
    ('Mo,We 9:00-12:00', ['1 09:00-12:00', '3 09:00-12:00']),
    // A semana dá a volta pelo domingo
    ('Sa-Mo 10:00-18:00', ['1 10:00-18:00', '6 10:00-18:00', '7 10:00-18:00']),
    ('Sa 12:00-15:30,18:00-22:00; Su off', ['6 12:00-15:30', '6 18:00-22:00']),
    // Vírgula soma, inclusive com outros dias depois dela
    (
      'Th 11:30-00:30, Fr-Sa 11:30-01:30',
      ['4 11:30-00:30', '5 11:30-01:30', '6 11:30-01:30'],
    ),
    (
      'Fr,Su 12:00-15:30, Fr 19:00-23:30',
      ['5 12:00-15:30', '5 19:00-23:30', '7 12:00-15:30'],
    ),
    // Ponto e vírgula substitui os mesmos dias
    ('Mo-Tu 10:00-18:00; Tu 10:00-20:00;', ['1 10:00-18:00', '2 10:00-20:00']),
    ('Fr 20:00-26:00', ['5 20:00-02:00']),
    ('Fr 00:00-24:00', ['5 00:00-00:00']),
  ]) {
    test('entende "$texto"', () => expect(lido(texto), esperado));
  }

  test('sem dias, vale para todos; 24/7 não fecha', () {
    expect(lido('11:30-15:30'), hasLength(7));
    final sempre = lerHorarioOsm('24/7', -180)!;
    expect(sempre.abertoEm(DateTime.utc(2026, 12, 27, 6, 59)), isTrue);
    expect(sempre.periodos, hasLength(7));
  });

  for (final texto in [
    '',
    ';',
    'Mo',
    'Mo-Fr',
    'Mo-Fr 10:00',
    'Mo-Fr 18:00+',
    'Mo-Fr 10:00-18:00; PH off',
    'Mo-Fr 10:00-18:00 "sob reserva"',
    'Jan-Mar 10:00-18:00',
    'sunrise-sunset',
    'Mo-Fr 25:00-26:00',
    'Mo-Fr 10:70-18:00',
    'Mo-Fr 10:00-10:00',
    'Mo-Fr 10:00-40:00',
    'Xx 10:00-18:00',
    'Seg a sex, das 9h às 18h',
    'Mo-Fr 10:00-18:00 || "ligar antes"',
  ]) {
    test('não adivinha "$texto"', () => expect(lido(texto), isNull));
  }

  test('sem fuso conhecido, o horário não serve', () {
    expect(lerHorarioOsm('24/7', null), isNull);
    expect(lerHorarioOsm(null, -180), isNull);
  });
}
