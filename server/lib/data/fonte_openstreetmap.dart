import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../core/texto.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'fotos_commons.dart';
import 'fotos_por_perto.dart';
import 'fuso.dart';
import 'horario_osm.dart';
import 'lugar_adulto.dart';
import 'pedido_externo.dart';
import 'site_osm.dart';
import 'texto_externo.dart';

/// Um lugar e a referência à foto dele, se houver.
typedef _Achado = ({Ponto ponto, String? foto});

/// Lugares do OpenStreetMap, pela API pública Overpass, com fotos do Wikimedia
/// Commons quando o mapa aponta uma ou o Wikidata tem o mesmo lugar.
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

  /// As fotos são procuradas só para os mais próximos do centro.
  static const _maximoDeFotos = 200;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const [
    '© colaboradores do OpenStreetMap',
    'Fotos: Wikimedia Commons',
  ];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    // Junto com os lugares, para não somar as duas esperas
    final porPerto = FotosPorPerto.procurar(_cliente, area, registrar);
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'POST',
        _endereco,
        prazo: _prazo,
        formulario: {'data': consultaOverpass(area)},
      );
      if (r.statusCode != 200) return _falhou('status ${r.statusCode}');
      return switch (_ler(jsonDecode(utf8.decode(r.bodyBytes)))) {
        Ok(:final valor) => Ok(
          await _comFotos(valor, area.centro, await porPerto),
        ),
        Erro(:final falha) => Erro(falha),
      };
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  Future<List<Ponto>> _comFotos(
    List<_Achado> doMapa,
    Coordenada centro,
    FotosPorPerto porPerto,
  ) async {
    final achados = [
      for (final (:ponto, :foto) in doMapa)
        (ponto: ponto, foto: ponto.adulto ? null : foto ?? porPerto.de(ponto)),
    ];
    final comReferencia = [
      for (final a in achados)
        if (a.foto case final foto?) (centro.distanciaAte(a.ponto.local), foto),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final fotos = comReferencia.isEmpty
        ? const <String, FotoLivre>{}
        : await FotosDoCommons(
            cliente: _cliente,
            registrar: registrar,
          ).procurar([
            for (final (_, foto) in comReferencia.take(_maximoDeFotos)) foto,
          ]);
    return _umPorFoto([
      for (final (:ponto, :foto) in achados)
        if (fotos[foto] case final livre?)
          ponto.comFoto(livre.endereco, livre.credito)
        else
          ponto,
    ]);
  }

  /// Vizinhos do mesmo tipo com a mesma foto são um lugar só, com dois nomes:
  /// "Museu X" e "Museu X - Edifício Y". Fica o que tiver horário e, no
  /// empate, o de nome mais curto.
  static List<Ponto> _umPorFoto(List<Ponto> pontos) {
    final unicos = <Ponto>[];
    final porFoto = <String, List<int>>{};
    for (final p in pontos) {
      final foto = p.foto;
      final iguais = foto == null ? const <int>[] : porFoto[foto] ??= [];
      final i = iguais.firstWhereOrNull(
        (i) =>
            unicos[i].categoria == p.categoria &&
            unicos[i].local.distanciaAte(p.local) < 150,
      );
      if (i == null) {
        if (foto != null) iguais.add(unicos.length);
        unicos.add(p);
        continue;
      }
      final antes = unicos[i];
      final melhor = (antes.horario == null) == (p.horario == null)
          ? p.nome.length < antes.nome.length
          : antes.horario == null;
      if (melhor) unicos[i] = p;
    }
    return unicos;
  }

  Result<List<_Achado>> _ler(Object? json) {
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
  /// horário, com a foto de qualquer um deles.
  static List<_Achado> _semRepetidos(List<_Achado> achados) {
    final porNome = <String, List<_Achado>>{};
    for (final a in achados) {
      final iguais = porNome[simplificar(a.ponto.nome)] ??= [];
      final i = iguais.indexWhere((b) => a.ponto.mesmoLugarQue(b.ponto));
      if (i < 0) {
        iguais.add(a);
      } else {
        final b = iguais[i];
        final trocar = b.ponto.horario == null && a.ponto.horario != null;
        iguais[i] = (
          ponto: trocar ? a.ponto : b.ponto,
          foto: trocar ? a.foto ?? b.foto : b.foto ?? a.foto,
        );
      }
    }
    return [for (final iguais in porNome.values) ...iguais];
  }

  /// Nulo quando falta o essencial: sem nome ou posição, não há o que mostrar.
  static _Achado? _ponto(Object? json, DateTime agora) {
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
      final ponto = Ponto(
        id: 'osm-${tipo[0]}$id',
        nome: nome,
        categoria: categoria,
        local: local,
        endereco: _enderecoEscrito(marcas),
        site: siteOsm(marcas),
        horario: lerHorarioOsm(horario is String ? horario : null, fuso),
        fusoMinutos: fuso,
        adulto: lugarAdulto(marcas),
      );
      return (ponto: ponto, foto: FotosDoCommons.referencia(marcas));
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
        'nightclub' || 'stripclub' || 'swingerclub' => Categoria.balada,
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

  Erro<T> _falhou<T>(String motivo) {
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
      '${em('amenity', [..._comida, 'cinema', ...casasAdultas])}'
      '${em('tourism', _turismo)}'
      ');out tags center qt;';
}
