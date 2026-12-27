import '../domain/horario.dart';
import '../domain/ponto_interesse.dart';
import '../domain/quando.dart';

export '../domain/quando.dart';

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
    Fechado(:final abreEm?) =>
      'Fechado, abre ${quandoComeca(abreEm, agora, fuso)}',
  };
}

/// Horário de hoje: "12:00 às 15:00 e 19:00 às 23:00".
String horarioDeHoje(Horario horario, DateTime agora) {
  String escrever(Periodo p) => p.abre == 0 && p.fecha % (24 * 60) == 0
      ? '24 horas'
      : '${minutosEscritos(p.abre)} às ${minutosEscritos(p.fecha)}';
  final partes = [
    if (horario.desdeOntem(agora) case final p?) 'desde ontem, ${escrever(p)}',
    ...horario.deHoje(agora).map(escrever),
  ];
  return partes.isEmpty ? 'Hoje não abre' : partes.join(' e ');
}
