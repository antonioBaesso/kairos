import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/idioma.dart';
import '../core/log.dart';
import '../domain/detalhes.dart';
import 'detalhes_osm.dart';
import 'pedido_externo.dart';
import 'site_osm.dart';
import 'texto_externo.dart';

typedef DoWikidata = ({String? site, Detalhes detalhes});

/// Site e contato do Wikidata e resumo da Wikipédia, para os lugares que o
/// OpenStreetMap liga a um item do Wikidata ("Q123").
final class DetalhesDaWikimedia {
  const DetalhesDaWikimedia({
    required this._cliente,
    required this.registrar,
    this.prazo = const Duration(seconds: 5),
  });

  final http.Client _cliente;
  final Registrar registrar;

  /// Para todos os pedidos juntos: nada disto pode atrasar os lugares.
  final Duration prazo;

  /// O limite da Wikipédia para trechos por pedido.
  static const _porPedido = 20;

  /// Sem contato no `user-agent`, a Wikimedia aceita 10 pedidos por minuto, e
  /// as fotos já usam metade deles.
  static const _maximoDeResumos = 2 * _porPedido;

  static const _servidores = {
    Idioma.portugues: 'pt.wikipedia.org',
    Idioma.ingles: 'en.wikipedia.org',
  };

  /// O que foi achado, por item. O que falhar fica de fora. Os primeiros de
  /// [itens] têm preferência nos resumos.
  Future<Map<String, DoWikidata>> procurar(Iterable<String> itens) async {
    final passou = Stopwatch()..start();
    if (itens.isEmpty) return const {};
    final List<Object?> linhas;
    try {
      linhas = await _itens(itens.toSet(), prazo);
    } on Exception catch (e) {
      registrar('Wikidata: ${motivoDaFalha(e)}');
      return const {};
    }
    final porItem = <String, Object?>{};
    for (final l in linhas) {
      // Um item com dois sites vem em duas linhas: vale a primeira
      if (_valor(l, 'i')?.split('/').last case final item?) {
        porItem.putIfAbsent(item, () => l);
      }
    }
    final resumos = <Idioma, Map<String, Resumo>>{};
    await Future.wait([
      for (final lingua in Idioma.values)
        _resumos(
          lingua,
          {for (final i in itens) ?_artigo(porItem[i], lingua)}
              .take(_maximoDeResumos),
          passou,
        ).then((r) => resumos[lingua] = r),
    ]);

    return {
      for (final MapEntry(key: item, value: linha) in porItem.entries)
        item: (
          site: siteOsm({'website': _valor(linha, 'site')}),
          detalhes: Detalhes(
            telefone: lerTelefone(_valor(linha, 'telefone')),
            instagram: lerInstagram(_valor(linha, 'instagram')),
            resumos: {
              for (final lingua in Idioma.values)
                lingua: ?resumos[lingua]?[_artigo(linha, lingua)],
            },
          ),
        ),
    };
  }

  Future<List<Object?>> _itens(Set<String> itens, Duration prazo) async {
    final r = await pedirForaComPrazo(
      _cliente,
      'GET',
      Uri.https('query.wikidata.org', '/sparql', {
        'format': 'json',
        'query':
            'SELECT ?i ?site ?telefone ?instagram ?portugues ?ingles '
            '{VALUES ?i {${itens.map((i) => 'wd:$i').join(' ')}} '
            'OPTIONAL{?i wdt:P856 ?site} OPTIONAL{?i wdt:P1329 ?telefone} '
            'OPTIONAL{?i wdt:P2003 ?instagram} '
            '${[for (final MapEntry(key: lingua, value: servidor) in _servidores.entries) 'OPTIONAL{?${lingua.name} schema:about ?i; '
                  'schema:isPartOf <https://$servidor/>}'].join(' ')}}',
      }),
      prazo: prazo,
    );
    if (jsonDecode(utf8.decode(r.bodyBytes))
        case {'results': {'bindings': final List<Object?> linhas}}
        when r.statusCode == 200) {
      return linhas;
    }
    throw const FormatException('resposta fora do formato');
  }

  /// O começo de cada artigo, pelo endereço dele.
  Future<Map<String, Resumo>> _resumos(
    Idioma lingua,
    Iterable<String> artigos,
    Stopwatch passou,
  ) async {
    final porTitulo = {
      for (final a in artigos)
        Uri.parse(a).pathSegments.last.replaceAll('_', ' '): a,
    };
    final titulos = porTitulo.keys.toList();
    final resumos = <String, Resumo>{};
    try {
      for (var i = 0; i < titulos.length; i += _porPedido) {
        final r = await pedirForaComPrazo(
          _cliente,
          'GET',
          Uri.https(_servidores[lingua]!, '/w/api.php', {
            'action': 'query',
            'format': 'json',
            'formatversion': '2',
            'prop': 'extracts',
            'exintro': '1',
            'explaintext': '1',
            'exsentences': '2',
            'exlimit': '$_porPedido',
            'titles': titulos.skip(i).take(_porPedido).join('|'),
          }),
          prazo: prazo - passou.elapsed,
        );
        if (jsonDecode(utf8.decode(r.bodyBytes))
            case {'query': {'pages': final List<Object?> paginas}}
            when r.statusCode == 200) {
          for (final p in paginas) {
            if (p case {'title': final String titulo, 'extract': final texto}) {
              final limpo = textoExterno(texto, maximo: 500);
              final artigo = porTitulo[titulo];
              if (limpo != null && artigo != null) {
                resumos[artigo] = (texto: limpo, pagina: artigo);
              }
            }
          }
        } else {
          throw const FormatException('resposta fora do formato');
        }
      }
    } on Exception catch (e) {
      registrar('Wikipédia: ${motivoDaFalha(e)}');
    }
    return resumos;
  }

  static String? _artigo(Object? linha, Idioma lingua) {
    final endereco = _valor(linha, lingua.name);
    final uri = Uri.tryParse(endereco ?? '');
    return uri != null &&
            uri.isScheme('https') &&
            uri.host == _servidores[lingua] &&
            uri.path.startsWith('/wiki/')
        ? endereco
        : null;
  }

  static String? _valor(Object? linha, String campo) => switch (linha) {
    final Map<String, Object?> l => switch (l[campo]) {
      {'value': final String valor} => valor,
      _ => null,
    },
    _ => null,
  };
}
