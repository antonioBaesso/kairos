import 'package:kairos/core/idioma.dart';

import '../domain/distancia.dart';
import '../domain/horario.dart';
import '../domain/ponto_interesse.dart';
import '../domain/quando.dart';

export '../domain/distancia.dart';
export '../domain/quando.dart';

/// O que o leitor de tela diz: "Bar do Zé, bar, a 300 metros, aberto".
String lugarFalado(
  PontoInteresse lugar,
  double? metros,
  DateTime agora, {
  bool doGosto = false,
  bool favorito = false,
}) => [
  lugar.nome,
  lugar.categoria.nome.toLowerCase(),
  if (metros != null) distanciaFalada(metros),
  switch (lugar.horario?.situacaoEm(agora)) {
    Aberto() => tr('open', 'aberto'),
    Fechado() => tr('closed', 'fechado'),
    null => tr('opening hours not provided', 'horário não informado'),
  },
  if (favorito) tr('favorite', 'favorito'),
  if (doGosto) tr('matches your taste', 'combina com seu gosto'),
].join(', ');

/// Como a situação aparece na tela: "Aberto até 22:00".
String situacaoEscrita(Horario? horario, DateTime agora) {
  if (horario == null) {
    return tr('Opening hours not provided', 'Horário não informado');
  }
  final fuso = horario.fusoMinutos;
  return switch (horario.situacaoEm(agora)) {
    Aberto(ate: null) => tr('Open 24 hours', 'Aberto 24 horas'),
    Aberto(:final ate?) => tr(
      'Open until ${ateQuando(ate, agora, fuso)}',
      'Aberto até ${ateQuando(ate, agora, fuso)}',
    ),
    Fechado(abreEm: null) => tr('Closed', 'Fechado'),
    Fechado(:final abreEm?) => tr(
      'Closed, opens ${quandoComeca(abreEm, agora, fuso)}',
      'Fechado, abre ${quandoComeca(abreEm, agora, fuso)}',
    ),
  };
}

/// Horário de hoje: "12:00 às 15:00 e 19:00 às 23:00".
String horarioDeHoje(Horario horario, DateTime agora) {
  String escrever(Periodo p) => p.abre == 0 && p.fecha % (24 * 60) == 0
      ? tr('24 hours', '24 horas')
      : tr(
          '${minutosEscritos(p.abre)} to ${minutosEscritos(p.fecha)}',
          '${minutosEscritos(p.abre)} às ${minutosEscritos(p.fecha)}',
        );
  final partes = [
    if (horario.desdeOntem(agora) case final p?)
      tr('since yesterday, ${escrever(p)}', 'desde ontem, ${escrever(p)}'),
    ...horario.deHoje(agora).map(escrever),
  ];
  return partes.isEmpty
      ? tr('Closed today', 'Hoje não abre')
      : partes.join(tr(' and ', ' e '));
}
