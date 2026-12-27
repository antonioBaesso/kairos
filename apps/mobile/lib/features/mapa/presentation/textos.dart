import '../domain/horario.dart';
import '../domain/ponto_interesse.dart';

/// "300 m" ou "1,2 km".
String distanciaCurta(double metros) {
  final (valor, km) = _distancia(metros);
  return '$valor ${km ? 'km' : 'm'}';
}

/// "a 300 metros".
String distanciaFalada(double metros) {
  final (valor, km) = _distancia(metros);
  final unidade = km ? 'quilômetro' : 'metro';
  return 'a $valor $unidade${valor == '1' ? '' : 's'}';
}

(String, bool) _distancia(double metros) {
  final dezenas = (metros / 10).round() * 10;
  if (dezenas < 1000) return ('$dezenas', false);
  if (metros >= 9950) return ('${(metros / 1000).round()}', true);
  final km = (metros / 1000).toStringAsFixed(1);
  return (km.replaceAll('.0', '').replaceAll('.', ','), true);
}

/// O que o leitor de tela diz: "Bar do Zé, bar, a 300 metros, aberto".
String lugarFalado(PontoInteresse lugar, double? metros, DateTime agora) => [
  lugar.nome,
  lugar.categoria.nome.toLowerCase(),
  if (metros != null) distanciaFalada(metros),
  switch (lugar.horario?.situacaoEm(agora)) {
    Aberto() => 'aberto',
    Fechado() => 'fechado',
    null => 'horário não informado',
  },
].join(', ');

/// Como a situação aparece na tela: "Aberto até 22:00".
String situacaoEscrita(Horario? horario, DateTime agora) {
  if (horario == null) return 'Horário não informado';
  final fuso = horario.fusoMinutos;
  return switch (horario.situacaoEm(agora)) {
    Aberto(ate: null) => 'Aberto 24 horas',
    Aberto(:final ate?) => 'Aberto até ${ateQuando(ate, agora, fuso)}',
    Fechado(abreEm: null) => 'Fechado',
    Fechado(:final abreEm?) => 'Fechado, abre ${_quando(abreEm, agora, fuso)}',
  };
}

/// Horário de hoje: "12:00 às 15:00 e 19:00 às 23:00".
String horarioDeHoje(Horario horario, DateTime agora) {
  String escrever(Periodo p) => p.abre == 0 && p.fecha % (24 * 60) == 0
      ? '24 horas'
      : '${_minutos(p.abre)} às ${_minutos(p.fecha)}';
  final partes = [
    if (horario.desdeOntem(agora) case final p?) 'desde ontem, ${escrever(p)}',
    ...horario.deHoje(agora).map(escrever),
  ];
  return partes.isEmpty ? 'Hoje não abre' : partes.join(' e ');
}

/// "20:00" na hora do lugar ou, se ela não for conhecida, na do aparelho.
String horaEscrita(DateTime instante, [int? fusoMinutos]) {
  final local = _local(instante, fusoMinutos);
  return _minutos(local.hour * 60 + local.minute);
}

/// Quando algo termina: "2:00" e, se faltar um dia ou mais, também o dia.
String ateQuando(DateTime fim, DateTime agora, [int? fusoMinutos]) =>
    fim.difference(agora) < const Duration(hours: 24)
    ? horaEscrita(fim, fusoMinutos)
    : _quando(fim, agora, fusoMinutos);

/// Quando algo começa: "hoje às 20:00", "amanhã às 9:00", "sexta às 22:00".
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
    0 => 'hoje',
    1 => 'amanhã',
    < 7 => _semana[b.weekday - 1],
    // Só o dia da semana seria ambíguo
    _ => '${_dois(b.day)}/${_dois(b.month)}',
  };
  return '$dia às ${horaEscrita(instante, fuso)}';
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

DateTime _local(DateTime instante, int? fuso) => fuso == null
    ? instante.toLocal()
    : instante.toUtc().add(Duration(minutes: fuso));

String _minutos(int total) => '${total ~/ 60 % 24}:${_dois(total % 60)}';

String _dois(int n) => '$n'.padLeft(2, '0');
