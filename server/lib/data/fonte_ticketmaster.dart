import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../core/idioma.dart';
import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'fuso.dart';
import 'geohash.dart';
import 'pedido_externo.dart';
import 'texto_externo.dart';

/// Eventos dos próximos dias, agrupados pelo local em que acontecem.
final class FonteTicketmaster implements FontePontos {
  const FonteTicketmaster({
    required http.Client cliente,
    required String chave,
    required this.relogio,
    required this.registrar,
  }) : _cliente = cliente,
       _chave = chave;

  final http.Client _cliente;
  final String _chave;
  final Relogio relogio;
  final Registrar registrar;

  static const _prazo = Duration(seconds: 10);

  /// Até onde o app mostra a programação de um lugar.
  static const _antecedencia = Duration(hours: 24);

  /// O que já começou pode ainda estar acontecendo. O que terminou, ou não diz
  /// quando termina, é descartado na leitura.
  static const _jaComecou = Duration(hours: 12);

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => [
    tr('Events: Ticketmaster', 'Eventos: Ticketmaster'),
  ];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    final agora = relogio.agora().toUtc();
    final endereco = Uri.https(
      'app.ticketmaster.com',
      '/discovery/v2/events.json',
      {
        'apikey': _chave,
        'geoPoint': geohash(area.centro),
        'radius': '${(area.raioMetros / 1000).ceil()}',
        'unit': 'km',
        'startDateTime': _instante(agora.subtract(_jaComecou)),
        'endDateTime': _instante(agora.add(_antecedencia)),
        'sort': 'date,asc',
        'size': '200',
        'locale': '*',
      },
    );
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'GET',
        endereco,
        prazo: _prazo,
      );
      if (r.statusCode != 200) return _falhou('status ${r.statusCode}');
      return _ler(jsonDecode(utf8.decode(r.bodyBytes)), agora);
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  Result<List<Ponto>> _ler(Object? json, DateTime agora) {
    if (json is! Map<String, Object?> || json['page'] == null) {
      return _falhou('resposta fora do formato');
    }
    // Sem eventos, `_embedded` não vem
    final eventos = switch (json) {
      {'_embedded': {'events': final List<Object?> lista}} => lista,
      _ => const <Object?>[],
    };
    final porLocal = [for (final e in eventos) ?_evento(e, agora)]
        .groupListsBy((p) => p.id);
    return Ok([
      for (final pontos in porLocal.values)
        pontos.first.comProgramacao([for (final p in pontos) ...p.programacao]),
    ]);
  }

  /// O local com este único evento. Nulo sem hora marcada, sem lugar, se já
  /// passou ou se não vai acontecer.
  static Ponto? _evento(Object? json, DateTime agora) {
    if (json case {
      'name': final Object? titulo,
      'dates': {'start': final Map<String, Object?> comeco} && final Map datas,
      '_embedded': {'venues': [final Map<String, Object?> lugar, ...]},
    }) {
      final inicio = _hora(comeco);
      final nome = textoExterno(lugar['name']);
      final id = textoExterno(lugar['id']);
      final local = _local(lugar['location']);
      final evento = textoExterno(titulo);
      if (inicio == null ||
          nome == null ||
          id == null ||
          local == null ||
          evento == null ||
          _naoAcontece(datas['status'])) {
        return null;
      }
      final programacao = Programacao(
        titulo: evento,
        descricao: '',
        inicio: inicio,
        fim: _fim(datas['end']),
      );
      if (!programacao.aindaValeEm(agora)) return null;
      return Ponto(
        id: 'tm-$id',
        nome: nome,
        categoria: _categoria(json['classifications']),
        local: local,
        endereco: _endereco(lugar),
        fusoMinutos: fusoEm(local, agora),
        programacao: [programacao],
        temas: _temas(json['classifications']),
      );
    }
    return null;
  }

  static DateTime? _hora(Map<String, Object?> comeco) {
    const semHora = ['dateTBD', 'dateTBA', 'timeTBA', 'noSpecificTime'];
    if (semHora.any((c) => comeco[c] == true)) return null;
    return _data(comeco['dateTime']);
  }

  /// A maioria dos eventos não diz quando termina.
  static DateTime? _fim(Object? fim) => switch (fim) {
    {'approximate': true} || {'noSpecificTime': true} => null,
    {'dateTime': final Object? hora} => _data(hora),
    _ => null,
  };

  static DateTime? _data(Object? texto) =>
      texto is String ? DateTime.tryParse(texto)?.toUtc() : null;

  static bool _naoAcontece(Object? status) => switch (status) {
    {'code': 'cancelled' || 'canceled' || 'postponed'} => true,
    _ => false,
  };

  static Coordenada? _local(Object? json) {
    if (json case {
      'latitude': final String latitude,
      'longitude': final String longitude,
    }) {
      final lat = double.tryParse(latitude);
      final lng = double.tryParse(longitude);
      if (lat != null && lng != null && lat.abs() <= 90 && lng.abs() <= 180) {
        return Coordenada(lat, lng);
      }
    }
    return null;
  }

  static Categoria _categoria(Object? classificacoes) =>
      switch (classificacoes) {
        [{'segment': {'name': 'Music'}}, ...] => Categoria.balada,
        [{'segment': {'name': 'Film'}}, ...] => Categoria.cinema,
        _ => Categoria.turismo,
      };

  static List<String> _temas(Object? classificacoes) =>
      switch (classificacoes) {
        [{'segment': {'name': 'Arts & Theatre'}}, ...] => const ['teatro'],
        _ => const [],
      };

  static String? _endereco(Map<String, Object?> lugar) {
    final partes = [
      if (lugar case {'address': {'line1': final Object? rua}})
        ?textoExterno(rua),
      if (lugar case {'city': {'name': final Object? cidade}})
        ?textoExterno(cidade),
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  /// A API não aceita frações de segundo.
  static String _instante(DateTime d) =>
      '${d.toIso8601String().substring(0, 19)}Z';

  Erro<List<Ponto>> _falhou(String motivo) {
    registrar('Ticketmaster: $motivo');
    return const Erro(FonteIndisponivel('a fonte de eventos está fora do ar'));
  }
}
