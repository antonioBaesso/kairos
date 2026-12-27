import 'package:kairos/core/idioma.dart';

/// "20:00" na hora do lugar ou, se ela não for conhecida, na do aparelho.
String horaEscrita(DateTime instante, [int? fusoMinutos]) {
  final local = _local(instante, fusoMinutos);
  return minutosEscritos(local.hour * 60 + local.minute);
}

/// Quando algo termina: "2:00" e, se faltar um dia ou mais, também o dia.
String ateQuando(DateTime fim, DateTime agora, [int? fusoMinutos]) =>
    fim.difference(agora) < const Duration(hours: 24)
    ? horaEscrita(fim, fusoMinutos)
    : _quando(fim, agora, fusoMinutos);

/// Quando algo começa: "hoje às 20:00", "amanhã às 9:00", "sexta às 22:00" ou,
/// em inglês, "today at 20:00".
String quandoComeca(DateTime inicio, DateTime agora, [int? fusoMinutos]) =>
    _quando(inicio, agora, fusoMinutos);

String _quando(DateTime instante, DateTime agora, int? fuso) {
  final (a, b) = (_local(agora, fuso), _local(instante, fuso));
  final dias = DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  final dia = switch (dias) {
    0 => tr('today', 'hoje'),
    1 => tr('tomorrow', 'amanhã'),
    < 7 => tr(_semanaEmIngles[b.weekday - 1], _semana[b.weekday - 1]),
    // Só o dia da semana seria ambíguo
    _ => tr(
      '${mesEmIngles(b.month)} ${b.day}',
      '${_dois(b.day)}/${_dois(b.month)}',
    ),
  };
  final hora = horaEscrita(instante, fuso);
  return tr('$dia at $hora', '$dia às $hora');
}

const _semana = [
  'segunda',
  'terça',
  'quarta',
  'quinta',
  'sexta',
  'sábado',
  'domingo',
];

const _semanaEmIngles = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "Dec". Com o mês por extenso, dia e mês não se confundem entre países.
String mesEmIngles(int mes) => const [
  ...['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
  ...['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
][mes - 1];

DateTime _local(DateTime instante, int? fuso) => fuso == null
    ? instante.toLocal()
    : instante.toUtc().add(Duration(minutes: fuso));

/// "9:05", a partir dos minutos desde a meia-noite.
String minutosEscritos(int total) => '${total ~/ 60 % 24}:${_dois(total % 60)}';

String _dois(int n) => '$n'.padLeft(2, '0');
