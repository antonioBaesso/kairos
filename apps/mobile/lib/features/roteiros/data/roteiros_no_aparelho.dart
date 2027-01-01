import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/lugar_guardado.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/roteiro_agendado.dart';

/// Guarda os roteiros marcados nas preferências do app, em JSON.
final class RoteirosNoAparelho implements RepositorioRoteiros {
  const RoteirosNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _chave = 'roteiros';

  @override
  Future<Result<List<RoteiroAgendado>>> ler() async {
    try {
      final texto = await _preferencias.getString(_chave);
      if (texto == null) return const Ok([]);
      if (jsonDecode(texto) case final List<Object?> roteiros) {
        return Ok(roteiros.map(_ler).toList());
      }
      return Erro(_naoLeu);
    } on PlatformException {
      return Erro(_naoLeu);
    } on FormatException {
      return Erro(_naoLeu);
    }
  }

  @override
  Future<Result<void>> gravar(List<RoteiroAgendado> roteiros) async {
    try {
      await _preferencias.setString(
        _chave,
        jsonEncode([for (final r in roteiros) _escrever(r)]),
      );
      return const Ok(null);
    } on PlatformException {
      return Erro(
        FalhaRoteiro(
          tr(
            "Couldn't save on this device. Try again.",
            'Não foi possível guardar no aparelho. Tente de novo.',
          ),
        ),
      );
    }
  }

  static FalhaRoteiro get _naoLeu => FalhaRoteiro(
    tr(
      "Couldn't open the itineraries saved on this device.",
      'Não foi possível abrir os roteiros guardados no aparelho.',
    ),
  );
}

Map<String, Object?> _escrever(RoteiroAgendado r) => {
  'id': r.id,
  'inicio': _instante(r.inicio),
  'calculadoEm': _instante(r.calculadoEm),
  'transporte': r.transporte.codigo,
  'tipos': [for (final t in r.tipos) t.name],
  'km': r.km,
  'ficticio': r.ficticio,
  'retiradas': r.retiradas,
  'favoritos': r.favoritos,
  'surpresa': r.surpresa,
  'enviados': [
    for (final e in r.enviados)
      {
        'lugar': e.lugar,
        'inicio': _instante(e.inicio),
        'fim': _instante(e.fim),
      },
  ],
  'partida': switch (r.partida) {
    null => null,
    final c => {
      'nome': c.nome,
      'regiao': c.regiao,
      'lat': c.centro.lat,
      'lng': c.centro.lng,
    },
  },
  'pedidas': [
    for (final p in r.pedidas)
      {
        'lugar': escreverLugar(p.lugar),
        'chegada': _instante(p.chegada),
        'saida': _instante(p.saida),
      },
  ],
  'paradas': [
    for (final p in r.paradas)
      {
        'lugar': escreverLugar(p.lugar),
        'chegada': _instante(p.chegada),
        'saida': _instante(p.saida),
        'minutos': p.minutos,
        'trocada': p.trocada,
      },
  ],
};

String _instante(DateTime i) => i.toUtc().toIso8601String();

RoteiroAgendado _ler(Object? json) {
  if (json case {
    'id': final String id,
    'inicio': final String inicio,
    'calculadoEm': final String calculadoEm,
    'transporte': final String transporte,
    'tipos': final List<Object?> tipos,
    'km': final int km,
    'ficticio': final bool ficticio,
    'retiradas': final int retiradas,
    'partida': final Object? partida,
    'pedidas': [_, ...] && final List<Object?> pedidas,
    'paradas': [_, ...] && final List<Object?> paradas,
  }) {
    return RoteiroAgendado(
      id: id,
      inicio: DateTime.parse(inicio),
      calculadoEm: DateTime.parse(calculadoEm),
      transporte:
          Transporte.ler(transporte) ??
          (throw const FormatException('transporte')),
      tipos: {
        for (final t in tipos)
          Categoria.values.asNameMap()[t] ??
              (throw const FormatException('tipo')),
      },
      km: km,
      ficticio: ficticio,
      retiradas: retiradas,
      favoritos: switch (json['favoritos']) {
        // Nulo também no que foi guardado antes de existir a pergunta
        final bool? usar => usar,
        _ => throw const FormatException('favoritos'),
      },
      surpresa: switch (json['surpresa']) {
        // Guardado antes de existir a surpresa
        null => false,
        final bool surpresa => surpresa,
        _ => throw const FormatException('surpresa'),
      },
      partida: partida == null ? null : _lerPartida(partida),
      enviados: switch (json['enviados']) {
        // Guardado antes de existir o envio
        null => const {},
        final List<Object?> enviados => enviados.map(_lerEnvio).toSet(),
        _ => throw const FormatException('enviados'),
      },
      pedidas: pedidas.map(_lerPedida).toList(),
      paradas: paradas.map(_lerParada).toList(),
    );
  }
  throw const FormatException('roteiro');
}

Cidade _lerPartida(Object json) => switch (json) {
  {
    'nome': final String nome,
    'regiao': final String regiao,
    'lat': final num lat,
    'lng': final num lng,
  } =>
    Cidade(nome, regiao, Coordenada(lat.toDouble(), lng.toDouble())),
  _ => throw const FormatException('partida'),
};

Envio _lerEnvio(Object? json) => switch (json) {
  {
    'lugar': final String lugar,
    'inicio': final String inicio,
    'fim': final String fim,
  } =>
    (lugar: lugar, inicio: DateTime.parse(inicio), fim: DateTime.parse(fim)),
  _ => throw const FormatException('envio'),
};

Visita _lerPedida(Object? json) => switch (json) {
  {
    'lugar': final Object? lugar,
    'chegada': final String chegada,
    'saida': final String saida,
  } =>
    (
      lugar: lerLugarGuardado(lugar),
      chegada: DateTime.parse(chegada),
      saida: DateTime.parse(saida),
    ),
  _ => throw const FormatException('pedida'),
};

ParadaAgendada _lerParada(Object? json) => switch (json) {
  {
    'lugar': final Object? lugar,
    'chegada': final String chegada,
    'saida': final String saida,
    'minutos': final int minutos,
    'trocada': final bool trocada,
  } =>
    ParadaAgendada(
      lugar: lerLugarGuardado(lugar),
      chegada: DateTime.parse(chegada),
      saida: DateTime.parse(saida),
      minutos: minutos,
      trocada: trocada,
    ),
  _ => throw const FormatException('parada'),
};
