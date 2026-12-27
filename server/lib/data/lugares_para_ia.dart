import 'dart:convert';

import '../domain/assistente.dart';
import '../domain/ponto.dart';

/// O que o modelo recebe: um JSON em que a pergunta e os dados dos lugares são
/// campos separados. Não inclui a coordenada da pessoa.
String perguntaParaJson(Pergunta p) {
  final agora = p.momento.instante;
  return jsonEncode({
    'pergunta': p.mensagem,
    'agora': _local(agora, p.momento.fusoMinutos),
    'diaDaSemana': _dias[_mover(agora, p.momento.fusoMinutos).weekday - 1],
    'lugares': [
      for (final (:ponto, :metros) in p.lugares)
        _lugar(ponto, metros, p.momento),
    ],
  });
}

Map<String, Object?> _lugar(Ponto p, int metros, Momento momento) {
  final fuso = p.fusoMinutos ?? p.horario?.fusoMinutos ?? momento.fusoMinutos;
  final hoje = _mover(momento.instante, fuso).weekday;
  return {
    'id': p.id,
    'nome': _curto(p.nome),
    'categoria': p.categoria.name,
    'metros': metros,
    if (p.endereco case final e?) 'endereco': _curto(e),
    'situacao': switch (p.horario?.abertoEm(momento.instante)) {
      true => 'aberto',
      false => 'fechado',
      null => 'horário não informado',
    },
    if (p.horario case final h?)
      'horarioDeHoje': [
        for (final t in h.periodos)
          if (t.dia == hoje) '${_relogio(t.abre)} às ${_relogio(t.fecha)}',
      ],
    if (p.programacao.isNotEmpty)
      'programacao': [
        for (final e in p.programacao.take(3))
          {
            'titulo': _curto(e.titulo),
            if (e.descricao.isNotEmpty) 'descricao': _curto(e.descricao),
            'comeca': _local(e.inicio, fuso),
            if (e.fim case final fim?) 'termina': _local(fim, fuso),
          },
      ],
  };
}

const _dias = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

/// Conta por `runes` para não partir um emoji ao meio.
String _curto(String texto) => texto.runes.length <= 200
    ? texto
    : '${String.fromCharCodes(texto.runes.take(200))}…';

DateTime _mover(DateTime d, int fuso) => d.toUtc().add(Duration(minutes: fuso));

/// "2026-12-27T20:30", na hora do lugar.
String _local(DateTime d, int fuso) =>
    _mover(d, fuso).toIso8601String().substring(0, 16);

String _relogio(int minutos) =>
    '${'${minutos ~/ 60 % 24}'.padLeft(2, '0')}:'
    '${'${minutos % 60}'.padLeft(2, '0')}';
