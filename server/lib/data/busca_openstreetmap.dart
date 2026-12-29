import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../core/result.dart';
import '../core/texto.dart';
import '../domain/coordenada.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';
import 'fuso.dart';
import 'horario_osm.dart';
import 'lugar_adulto.dart';
import 'marcas_osm.dart';
import 'overpass.dart';
import 'pedido_externo.dart';
import 'site_osm.dart';
import 'texto_externo.dart';

/// Procura no OpenStreetMap os lugares que servem a cada etapa.
final class BuscaOpenStreetMap implements BuscaDeEtapas {
  const BuscaOpenStreetMap({
    required http.Client cliente,
    required this.registrar,
    this.pausar = Future<void>.delayed,
  }) : _cliente = cliente;

  final http.Client _cliente;
  final Registrar registrar;
  final Pausa pausar;

  @override
  Future<Result<List<List<Candidato>>>> buscar(
    Coordenada centro,
    List<Etapa> etapas,
  ) async {
    try {
      final r = await consultarOverpass(
        _cliente,
        consultaDasEtapas(centro, etapas),
        registrar: registrar,
        pausar: pausar,
      );
      if (r == null) return _falhou('nenhum servidor respondeu');
      if (jsonDecode(utf8.decode(r.bodyBytes)) case {
        'elements': final List<Object?> elementos,
      }) {
        return Ok([for (final e in etapas) _candidatos(elementos, e, centro)]);
      }
      return _falhou('resposta fora do formato');
    } on Exception catch (e) {
      return _falhou(motivoDaFalha(e));
    }
  }

  static List<Candidato> _candidatos(
    List<Object?> elementos,
    Etapa etapa,
    Coordenada centro,
  ) {
    final vistos = <String>{};
    return [for (final e in elementos) ?_candidato(e, etapa, centro)]
        .sortedBy<num>((c) => _custo(c, etapa))
        .where((c) => vistos.add(simplificar(c.ponto.nome)))
        .toList();
  }

  static num _custo(Candidato c, Etapa etapa) =>
      c.metros +
      (c.combina ? 0 : 1000000) +
      // Quem pede um clube gay quer um feito para esse público
      (etapa.lgbt && c.detalhe.endsWith(_aceita) ? 100000 : 0) +
      // E quem pede só um clube não recebe primeiro um voltado ao público LGBT
      (!etapa.lgbt && c.detalhe.endsWith('LGBT') && !c.detalhe.endsWith(_aceita)
          ? 100000
          : 0) +
      (c.ponto.horario == null ? 1500 : 0) +
      // No mapa, praça também é parque, mas não é o que se espera de um
      (_praca.hasMatch(simplificar(c.ponto.nome)) ? 5000 : 0);

  static final _praca = RegExp('^(praca|largo|canteiro)');

  static Candidato? _candidato(Object? json, Etapa etapa, Coordenada centro) {
    if (json case {
      'type': final String tipo,
      'id': final int id,
      'tags': final Map<String, Object?> marcas,
    }) {
      final regra = _regras[etapa.tipo]!;
      final nome = textoExterno(marcas['name']);
      final local = localOsm(json);
      if (nome == null || local == null || !_serve(marcas, etapa.tipo)) {
        return null;
      }
      final fuso = fusoEm(local, etapa.chegada);
      final horario = marcas['opening_hours'];
      final cozinha = textoExterno(marcas['cuisine']);
      final voltado = lgbtVoltado.contains(marcas['lgbtq']);
      final lgbt = voltado || _lgbtBemVindo.contains(marcas['lgbtq']);
      // O valor da marca conta: poucos mirantes têm "mirante" no nome
      final onde = simplificar(
        '$nome ${cozinha ?? ''} ${marcas[regra.chave] ?? ''}',
      );
      final palavras = _limpas(etapa);
      return Candidato(
        ponto: Ponto(
          id: 'osm-${tipo[0]}$id',
          nome: nome,
          categoria: regra.categoria,
          local: local,
          endereco: enderecoOsm(marcas),
          site: siteOsm(marcas),
          horario: lerHorarioOsm(horario is String ? horario : null, fuso),
          fusoMinutos: fuso,
          adulto: lugarAdulto(marcas),
        ),
        metros: centro.distanciaAte(local).round(),
        combina:
            simplificar(nome) == simplificar(etapa.manter ?? '') ||
            (palavras.isEmpty || palavras.any(onde.contains)) &&
                (!etapa.lgbt || lgbt),
        lgbt: lgbt,
        detalhe: [?cozinha, if (lgbt) voltado ? 'LGBT' : _aceita].join(', '),
      );
    }
    return null;
  }

  Erro<T> _falhou<T>(String motivo) {
    registrar('Busca do roteiro: $motivo');
    return const Erro(FonteIndisponivel('a fonte de lugares está fora do ar'));
  }
}

const _aceita = 'aceita LGBT';
const _lgbtBemVindo = ['welcome', 'yes'];
const _lgbt = [...lgbtVoltado, ..._lgbtBemVindo];

bool _serve(Map<String, Object?> marcas, TipoEtapa tipo) {
  final regra = _regras[tipo]!;
  return regra.valores.contains(marcas[regra.chave]) ||
      // Sauna gay que também hospeda aparece no mapa como hotel
      tipo == TipoEtapa.sauna &&
          marcas['sauna'] == 'yes' &&
          lgbtVoltado.contains(marcas['lgbtq']) ||
      // Muitas sorveterias estão no mapa como café
      tipo == TipoEtapa.sorveteria &&
          const ['cafe', 'fast_food'].contains(marcas['amenity']) &&
          '${marcas['cuisine']}'.split(';').contains('ice_cream');
}

typedef _Regra = ({
  String chave,
  List<String> valores,
  Categoria categoria,

  /// Até onde procurar qualquer lugar do tipo, mesmo sem as palavras.
  int raio,

  /// Só os conhecidos: há milhares de praças sem nada para fazer.
  bool conhecidos,
});

const _raio = 8000;

const Map<TipoEtapa, _Regra> _regras = {
  TipoEtapa.parque: (
    chave: 'leisure',
    valores: ['park'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: true,
  ),
  TipoEtapa.compras: (
    chave: 'shop',
    valores: ['mall'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.cafe: (
    chave: 'amenity',
    valores: ['cafe'],
    categoria: Categoria.restaurante,
    raio: 1500,
    conhecidos: false,
  ),
  TipoEtapa.restaurante: (
    chave: 'amenity',
    valores: ['restaurant'],
    categoria: Categoria.restaurante,
    raio: 1500,
    conhecidos: false,
  ),
  TipoEtapa.bar: (
    chave: 'amenity',
    valores: ['bar', 'pub', 'biergarten'],
    categoria: Categoria.bar,
    raio: 2000,
    conhecidos: false,
  ),
  TipoEtapa.balada: (
    chave: 'amenity',
    valores: ['nightclub'],
    categoria: Categoria.balada,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.cinema: (
    chave: 'amenity',
    valores: ['cinema'],
    categoria: Categoria.cinema,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.teatro: (
    chave: 'amenity',
    valores: ['theatre', 'arts_centre'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.museu: (
    chave: 'tourism',
    valores: ['museum', 'gallery'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.turismo: (
    chave: 'tourism',
    valores: ['attraction', 'viewpoint'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: true,
  ),
  TipoEtapa.sauna: (
    chave: 'leisure',
    valores: ['sauna'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.sorveteria: (
    chave: 'amenity',
    valores: ['ice_cream'],
    categoria: Categoria.restaurante,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.boliche: (
    chave: 'leisure',
    valores: ['bowling_alley'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.praia: (
    chave: 'natural',
    valores: ['beach'],
    categoria: Categoria.turismo,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.swing: (
    chave: 'amenity',
    valores: ['swingerclub'],
    categoria: Categoria.balada,
    raio: _raio,
    conhecidos: false,
  ),
  TipoEtapa.strip: (
    chave: 'amenity',
    valores: ['stripclub'],
    categoria: Categoria.balada,
    raio: _raio,
    conhecidos: false,
  ),
};

/// O tipo do lugar e o público têm marcas próprias no mapa. Como palavras,
/// exigiriam que a boate se chamasse "boate".
final _semValor = RegExp(
  r'\b(gays?|lgbt\w*|queer|lesbicas?|lesbians?|clubs?|clubes?|nightclubs?|'
  r'baladas?|boates?|bar|bars|bares|pubs?|restaurantes?|restaurants?|'
  r'cafes?|cinemas?|saunas?)\b',
);

/// Nestes tipos, o nome do tipo é o próprio pedido.
final _nomeDoTipo = {
  TipoEtapa.sorveteria: RegExp(
    r'\b(sorvetes?|sorveterias?|ice cream|gelat\w*)\b',
  ),
  TipoEtapa.boliche: RegExp(r'\b(boliches?|bowling|alley)\b'),
  TipoEtapa.praia: RegExp(r'\b(praias?|beach|beaches)\b'),
  TipoEtapa.swing: RegExp(r'\b(casas?|de|swing\w*)\b'),
  TipoEtapa.strip: RegExp(r'\b(casas?|de|strip\w*)\b'),
};

/// As palavras vêm do modelo: só letras e números entram na consulta.
List<String> _limpas(Etapa etapa) => [
  for (final p in etapa.palavras)
    if (simplificar(p)
            .replaceAll(RegExp('[^a-z0-9 ]'), '')
            .replaceAll(_semValor, '')
            .replaceAll(_nomeDoTipo[etapa.tipo] ?? _semValor, '')
            .replaceAll(RegExp(' +'), ' ')
            .trim()
        case final limpa when limpa.length >= 3 && limpa.length <= 30)
      limpa,
].take(4).toList();

String consultaDasEtapas(Coordenada centro, List<Etapa> etapas) {
  final partes = <String>{};
  for (final e in etapas) {
    final r = _regras[e.tipo]!;
    String em(int raio, [String extra = '']) =>
        'nwr(around:$raio,${centro.lat},${centro.lng})["name"]'
        '["${r.chave}"~"^(${r.valores.join('|')})\$"]$extra;';
    partes.add(em(r.raio, r.conhecidos ? '["wikidata"]' : ''));
    final palavras = _limpas(e)
        .map((p) => _comAcentos(p).replaceAll(' ', '.{1,4}'))
        .join('|');
    if (palavras.isNotEmpty) {
      partes
        ..add(em(_raio, '["name"~"$palavras",i]'))
        ..add(em(_raio, '["cuisine"~"$palavras",i]'));
    }
    final nome = simplificar(e.manter ?? '').replaceAll(_foraDeNome, '');
    if (nome.length >= 3 && nome.length <= 120) {
      // O que era pontuação virou espaço
      final padrao = _comAcentos(nome).replaceAll(' ', '.{1,4}');
      partes.add(em(_raio, '["name"~"$padrao",i]'));
    }
    if (e.lgbt) partes.add(em(_raio, '["lgbtq"~"^(${_lgbt.join('|')})\$"]'));
    if (e.tipo == TipoEtapa.sauna) {
      partes.add(
        'nwr(around:$_raio,${centro.lat},${centro.lng})["name"]["sauna"="yes"]'
        '["lgbtq"~"^(${lgbtVoltado.join('|')})\$"];',
      );
    }
    if (e.tipo == TipoEtapa.sorveteria) {
      partes.add(
        'nwr(around:$_raio,${centro.lat},${centro.lng})["name"]'
        '["amenity"~"^(cafe|fast_food)\$"]["cuisine"~"ice_cream"];',
      );
    }
  }
  return '[out:json][timeout:20][maxsize:67108864];(${partes.join()}'
      ');out tags center qt 3000;';
}

final _foraDeNome = RegExp('[^a-z0-9 ]');

String _comAcentos(String palavra) => palavra.replaceAllMapped(
  RegExp('[aeiouc]'),
  (m) => switch (m[0]) {
    'a' => '(a|á|â|ã)',
    'e' => '(e|é|ê)',
    'i' => '(i|í)',
    'o' => '(o|ó|ô|õ)',
    'u' => '(u|ú)',
    _ => '(c|ç)',
  },
);
