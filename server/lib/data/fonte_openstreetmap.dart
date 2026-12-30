import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../core/idioma.dart';
import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../core/texto.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'detalhes_osm.dart';
import 'detalhes_wikimedia.dart';
import 'fotos_commons.dart';
import 'fotos_por_perto.dart';
import 'fuso.dart';
import 'horario_osm.dart';
import 'lugar_adulto.dart';
import 'marcas_osm.dart';
import 'overpass.dart';
import 'pedido_externo.dart';
import 'site_osm.dart';
import 'temas_osm.dart';
import 'texto_externo.dart';

/// Um lugar, a referência à foto dele e o item do Wikidata, se houver.
typedef _Achado = ({Ponto ponto, String? foto, String? item});

/// Lugares do OpenStreetMap, pela API pública Overpass, com fotos do Wikimedia
/// Commons quando o mapa aponta uma ou o Wikidata tem o mesmo lugar.
final class FonteOpenStreetMap implements FontePontos {
  const FonteOpenStreetMap({
    required this._cliente,
    required this.relogio,
    required this.registrar,
    this.pausar = Future<void>.delayed,
  });

  final http.Client _cliente;
  final Relogio relogio;
  final Registrar registrar;
  final Pausa pausar;

  /// As fotos são procuradas só para os mais próximos do centro.
  static const _maximoDeFotos = 200;
  static const _maximoDeDetalhes = 100;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => [
    tr('© OpenStreetMap contributors', '© colaboradores do OpenStreetMap'),
    tr('Photos: Wikimedia Commons', 'Fotos: Wikimedia Commons'),
  ];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    // Junto com os lugares, para não somar as duas esperas
    final porPerto = FotosPorPerto.procurar(_cliente, area, registrar);
    try {
      final r = await consultarOverpass(
        _cliente,
        consultaOverpass(area),
        registrar: registrar,
        pausar: pausar,
      );
      if (r == null) return _falhou('nenhum servidor respondeu');
      return switch (_ler(jsonDecode(utf8.decode(r.bodyBytes)))) {
        Ok(:final valor) => Ok(await _completos(valor, area.centro, porPerto)),
        Erro(:final falha) => Erro(falha),
      };
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  /// As fotos e os detalhes vêm ao mesmo tempo, para não somar as esperas.
  Future<List<Ponto>> _completos(
    List<_Achado> doMapa,
    Coordenada centro,
    Future<FotosPorPerto> porPerto,
  ) async {
    final itens = [
      for (final (:ponto, foto: _, :item) in doMapa)
        if (item != null && !ponto.adulto)
          (centro.distanciaAte(ponto.local), item),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final (comFotos, detalhes) = await (
      porPerto.then((p) => _comFotos(doMapa, centro, p)),
      DetalhesDaWikimedia(
        cliente: _cliente,
        registrar: registrar,
      ).procurar([for (final (_, i) in itens.take(_maximoDeDetalhes)) i]),
    ).wait;
    final porLugar = {for (final a in doMapa) a.ponto.id: ?detalhes[a.item]};
    return [
      for (final p in comFotos)
        if (porLugar[p.id] case (:final site, detalhes: final achados)?)
          p.completadoPor(site, achados)
        else
          p,
    ];
  }

  Future<List<Ponto>> _comFotos(
    List<_Achado> doMapa,
    Coordenada centro,
    FotosPorPerto porPerto,
  ) async {
    final achados = [
      for (final (:ponto, :foto, item: _) in doMapa)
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
          item: trocar ? a.item ?? b.item : b.item ?? a.item,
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
      final local = localOsm(json);
      if (nome == null || categoria == null || local == null) return null;
      final fuso = fusoEm(local, agora);
      final horario = marcas['opening_hours'];
      final ponto = Ponto(
        id: 'osm-${tipo[0]}$id',
        nome: nome,
        categoria: categoria,
        local: local,
        endereco: enderecoOsm(marcas),
        site: siteOsm(marcas),
        horario: lerHorarioOsm(horario is String ? horario : null, fuso),
        fusoMinutos: fuso,
        temas: temasOsm(marcas),
        fama: famaOsm(marcas),
        detalhes: detalhesOsm(marcas),
        adulto: lugarAdulto(marcas),
      );
      return (
        ponto: ponto,
        foto: FotosDoCommons.referencia(marcas),
        item: FotosDoCommons.item(marcas),
      );
    }
    return null;
  }

  static Categoria? _categoria(Map<String, Object?> marcas) =>
      switch (marcas['amenity']) {
        'nightclub' || 'stripclub' || 'swingerclub' => Categoria.balada,
        'bar' || 'pub' || 'biergarten' => Categoria.bar,
        'restaurant' => Categoria.restaurante,
        'cinema' => Categoria.cinema,
        'theatre' || 'arts_centre' => Categoria.turismo,
        _ => _turismo.contains(marcas['tourism']) ? Categoria.turismo : null,
      };

  Erro<T> _falhou<T>(String motivo) {
    registrar('OpenStreetMap: $motivo');
    return const Erro(FonteIndisponivel('a fonte de lugares está fora do ar'));
  }
}

const _comida = ['bar', 'pub', 'biergarten', 'nightclub', 'restaurant'];
const _palcos = ['theatre', 'arts_centre'];
const _turismo = ['attraction', 'museum', 'gallery', 'viewpoint'];

String consultaOverpass(Area area) {
  final (lat, lng) = (area.centro.lat, area.centro.lng);
  String em(String marca, List<String> valores) =>
      'nwr(around:${area.raioMetros},$lat,$lng)["name"]'
      '["$marca"~"^(${valores.join('|')})\$"];';
  return '[out:json][timeout:20][maxsize:67108864];('
      '${em('amenity', [..._comida, 'cinema', ..._palcos, ...casasAdultas])}'
      '${em('tourism', _turismo)}'
      ');out tags center qt;';
}
