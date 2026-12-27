import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../core/texto.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'fuso.dart';
import 'horario_osm.dart';
import 'pedido_externo.dart';
import 'texto_externo.dart';

/// Lugares do OpenStreetMap, pela API pública Overpass.
final class FonteOpenStreetMap implements FontePontos {
  const FonteOpenStreetMap({
    required http.Client cliente,
    required this.relogio,
    required this.registrar,
  }) : _cliente = cliente;

  final http.Client _cliente;
  final Relogio relogio;
  final Registrar registrar;

  static final _endereco = Uri.https('overpass-api.de', '/api/interpreter');
  static const _prazo = Duration(seconds: 25);

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const ['© colaboradores do OpenStreetMap'];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'POST',
        _endereco,
        prazo: _prazo,
        formulario: {'data': consultaOverpass(area)},
      );
      if (r.statusCode != 200) return _falhou('status ${r.statusCode}');
      return _ler(jsonDecode(utf8.decode(r.bodyBytes)));
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  Result<List<Ponto>> _ler(Object? json) {
    if (json case {'elements': final List<Object?> elementos}) {
      // Consulta interrompida responde 200, com a lista pela metade
      if (json case {'remark': final String aviso}
          when aviso.contains('error')) {
        return _falhou('consulta interrompida');
      }
      final agora = relogio.agora();
      return Ok(_semRepetidos([for (final e in elementos) ?_ponto(e, agora)]));
    }
    return _falhou('resposta fora do formato');
  }

  /// Um museu pode estar no mapa como terreno e como prédio. Fica o que tiver
  /// horário.
  static List<Ponto> _semRepetidos(List<Ponto> pontos) {
    final porNome = <String, List<Ponto>>{};
    for (final p in pontos) {
      final iguais = porNome[simplificar(p.nome)] ??= [];
      final i = iguais.indexWhere(p.mesmoLugarQue);
      if (i < 0) {
        iguais.add(p);
      } else if (iguais[i].horario == null && p.horario != null) {
        iguais[i] = p;
      }
    }
    return [for (final iguais in porNome.values) ...iguais];
  }

  /// Nulo quando falta o essencial: sem nome ou posição, não há o que mostrar.
  static Ponto? _ponto(Object? json, DateTime agora) {
    if (json case {
      'type': final String tipo,
      'id': final int id,
      'tags': final Map<String, Object?> marcas,
    }) {
      final nome = textoExterno(marcas['name']);
      final categoria = _categoria(marcas);
      final local = _local(json) ?? _local(json['center']);
      if (nome == null || categoria == null || local == null) return null;
      final fuso = fusoEm(local, agora);
      final horario = marcas['opening_hours'];
      return Ponto(
        id: 'osm-${tipo[0]}$id',
        nome: nome,
        categoria: categoria,
        local: local,
        endereco: _enderecoEscrito(marcas),
        horario: lerHorarioOsm(horario is String ? horario : null, fuso),
        fusoMinutos: fuso,
      );
    }
    return null;
  }

  static Coordenada? _local(Object? json) => switch (json) {
    {'lat': final num lat, 'lon': final num lng}
        when lat.abs() <= 90 && lng.abs() <= 180 =>
      Coordenada(lat.toDouble(), lng.toDouble()),
    _ => null,
  };

  static Categoria? _categoria(Map<String, Object?> marcas) =>
      switch (marcas['amenity']) {
        'nightclub' => Categoria.balada,
        'bar' || 'pub' || 'biergarten' => Categoria.bar,
        'restaurant' => Categoria.restaurante,
        'cinema' => Categoria.cinema,
        _ => _turismo.contains(marcas['tourism']) ? Categoria.turismo : null,
      };

  /// "Rua Augusta, 100 · Consolação, São Paulo", com o que houver.
  static String? _enderecoEscrito(Map<String, Object?> marcas) {
    String? junta(List<String> chaves) {
      final partes = [for (final c in chaves) ?textoExterno(marcas['addr:$c'])];
      return partes.isEmpty ? null : partes.join(', ');
    }

    final rua = marcas['addr:street'] == null
        ? null
        : junta(['street', 'housenumber']);
    final partes = [
      ?rua,
      ?junta(['suburb', 'city']),
    ];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  Erro<List<Ponto>> _falhou(String motivo) {
    registrar('OpenStreetMap: $motivo');
    return const Erro(FonteIndisponivel('a fonte de lugares está fora do ar'));
  }
}

const _comida = ['bar', 'pub', 'biergarten', 'nightclub', 'restaurant'];
const _turismo = ['attraction', 'museum', 'gallery', 'viewpoint'];

String consultaOverpass(Area area) {
  final (lat, lng) = (area.centro.lat, area.centro.lng);
  String em(String marca, List<String> valores) =>
      'nwr(around:${area.raioMetros},$lat,$lng)["name"]'
      '["$marca"~"^(${valores.join('|')})\$"];';
  return '[out:json][timeout:20][maxsize:67108864];('
      '${em('amenity', [..._comida, 'cinema'])}'
      '${em('tourism', _turismo)}'
      ');out tags center qt;';
}
