import 'dart:convert';
import 'dart:math' as math;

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
import 'regras_das_etapas.dart';
import 'site_osm.dart';
import 'temas_osm.dart';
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
    // O mesmo museu pode estar no mapa duas vezes, como terreno e prédio
    final itens = <String>{};
    return [for (final e in elementos) ?_candidato(e, etapa, centro)]
        .sortedBy<num>((c) => _custo(c.lugar, etapa) - _atracao(c.fama, etapa))
        .where((c) => c.item == null || itens.add(c.item!))
        .map((c) => c.lugar)
        .where((c) => vistos.add(simplificar(c.ponto.nome)))
        .toList();
  }

  static num _atracao(int fama, Etapa etapa) =>
      passeios.contains(etapa.tipo) ? math.min(fama, 5) * 2000 : 0;

  static num _custo(Candidato c, Etapa etapa) =>
      c.metros +
      (c.combina ? 0 : 1000000) +
      // Quem pede um clube gay quer um feito para esse público
      (etapa.lgbt && c.detalhe.endsWith(aceitaLgbt) ? 100000 : 0) +
      // E quem pede só um clube não recebe primeiro um voltado ao público LGBT
      (!etapa.lgbt &&
              c.detalhe.endsWith('LGBT') &&
              !c.detalhe.endsWith(aceitaLgbt)
          ? 100000
          : 0) +
      (c.ponto.horario == null ? 1500 : 0) +
      // No mapa, praça também é parque, mas não é o que se espera de um
      (_praca.hasMatch(simplificar(c.ponto.nome)) ? 5000 : 0);

  static final _praca = RegExp('^(praca|largo|canteiro)');

  static ({Candidato lugar, int fama, String? item})? _candidato(
    Object? json,
    Etapa etapa,
    Coordenada centro,
  ) {
    if (json case {
      'type': final String tipo,
      'id': final int id,
      'tags': final Map<String, Object?> marcas,
    }) {
      final regra = regrasDasEtapas[etapa.tipo]!;
      final nome = textoExterno(marcas['name']);
      final local = localOsm(json);
      if (nome == null ||
          local == null ||
          !serveParaEtapa(marcas, etapa.tipo)) {
        return null;
      }
      final fuso = fusoEm(local, etapa.chegada);
      final horario = marcas['opening_hours'];
      final cozinha = textoExterno(marcas['cuisine']);
      final voltado = lgbtVoltado.contains(marcas['lgbtq']);
      final lgbt = voltado || lgbtBemVindo.contains(marcas['lgbtq']);
      // O valor da marca conta: poucos mirantes têm "mirante" no nome
      final onde = simplificar(
        [
          nome,
          ?cozinha,
          ?marcas[regra.chave],
          // "MASP" só está nestas marcas
          ?marcas['short_name'],
          ?marcas['alt_name'],
          if (marcas['kids_area'] == 'yes') 'kids',
        ].join(' '),
      );
      final palavras = palavrasUteis(etapa);
      final conhecido = fama(marcas);
      final item = marcas['wikidata'];
      final lugar = Candidato(
        ponto: Ponto(
          id: 'osm-${tipo[0]}$id',
          nome: nome,
          categoria: regra.categoria,
          local: local,
          endereco: enderecoOsm(marcas),
          site: siteOsm(marcas),
          horario: lerHorarioOsm(horario is String ? horario : null, fuso),
          fusoMinutos: fuso,
          temas: temasOsm(marcas),
          fama: famaOsm(marcas),
          adulto: lugarAdulto(marcas),
        ),
        metros: centro.distanciaAte(local).round(),
        combina:
            simplificar(nome) == simplificar(etapa.manter ?? '') ||
            (palavras.isEmpty || palavras.any(onde.contains)) &&
                (!etapa.lgbt || lgbt),
        lgbt: lgbt,
        detalhe: [
          ?cozinha,
          if (passeios.contains(etapa.tipo) && conhecido >= famoso)
            'muito conhecido',
          if (lgbt) voltado ? voltadoLgbt : aceitaLgbt,
        ].join(', '),
      );
      return (
        lugar: lugar,
        fama: conhecido,
        item: item is String ? item : null,
      );
    }
    return null;
  }

  Erro<T> _falhou<T>(String motivo) {
    registrar('Busca do roteiro: $motivo');
    return const Erro(FonteIndisponivel('a fonte de lugares está fora do ar'));
  }
}

String consultaDasEtapas(Coordenada centro, List<Etapa> etapas) {
  final partes = <String>{};
  for (final e in etapas) {
    final r = regrasDasEtapas[e.tipo]!;
    String em(int raio, [String extra = '']) =>
        'nwr(around:$raio,${centro.lat},${centro.lng})["name"]'
        '["${r.chave}"~"^(${r.valores.join('|')})\$"]$extra;';
    partes.add(em(r.raio, r.conhecidos ? '["wikidata"]' : ''));
    final palavras = palavrasUteis(e)
        .map((p) => _comAcentos(p).replaceAll(' ', '.{1,4}'))
        .join('|');
    if (palavras.isNotEmpty) {
      final raio = math.max(raioDaBusca, r.raio);
      partes
        ..add(em(raio, '["name"~"$palavras",i]'))
        ..add(em(raio, '["cuisine"~"$palavras",i]'));
    }
    final nome = simplificar(e.manter ?? '').replaceAll(_foraDeNome, '');
    if (nome.length >= 3 && nome.length <= 120) {
      // O que era pontuação virou espaço
      final padrao = _comAcentos(nome).replaceAll(' ', '.{1,4}');
      partes.add(em(raioDaBusca, '["name"~"$padrao",i]'));
    }
    if (e.lgbt)
      partes.add(em(raioDaBusca, '["lgbtq"~"^(${lgbtQualquer.join('|')})\$"]'));
    if (e.tipo == TipoEtapa.museu) {
      partes.add(
        'nwr(around:${r.raio},${centro.lat},${centro.lng})["name"]'
        '["amenity"="planetarium"];',
      );
    }
    if (e.tipo == TipoEtapa.sauna) {
      partes.add(
        'nwr(around:$raioDaBusca,${centro.lat},${centro.lng})["name"]["sauna"="yes"]'
        '["lgbtq"~"^(${lgbtVoltado.join('|')})\$"];',
      );
    }
    if (e.tipo == TipoEtapa.sorveteria) {
      partes.add(
        'nwr(around:$raioDaBusca,${centro.lat},${centro.lng})["name"]'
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
