import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../core/texto.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'pedido_externo.dart';

typedef _Foto = ({Coordenada local, String arquivo});

/// Lugares do Wikidata com foto, para os que o OpenStreetMap não liga a ele.
final class FotosPorPerto {
  const FotosPorPerto._(this._porNome);

  const FotosPorPerto.nenhuma() : _porNome = const {};

  final Map<String, List<_Foto>> _porNome;

  /// Mesmo nome a esta distância, em metros, é o mesmo lugar: os dois mapas
  /// marcam pontos diferentes de um prédio grande.
  static const _perto = 200;

  /// O serviço às vezes leva 15 s, e as fotos não podem segurar os lugares.
  static const _prazo = Duration(seconds: 4);

  /// O arquivo do Commons ("File:Praça.jpg") do lugar, se houver.
  String? de(Ponto ponto) {
    for (final (:local, :arquivo)
        in _porNome[simplificar(ponto.nome)] ?? const <_Foto>[]) {
      if (ponto.local.distanciaAte(local) < _perto) return arquivo;
    }
    return null;
  }

  static Future<FotosPorPerto> procurar(
    http.Client cliente,
    Area area,
    Registrar registrar,
  ) async {
    try {
      final r = await pedirForaComPrazo(
        cliente,
        'GET',
        Uri.https('query.wikidata.org', '/sparql', {
          'format': 'json',
          'query': _consulta(area),
        }),
        prazo: _prazo,
      );
      if (jsonDecode(utf8.decode(r.bodyBytes))
          case {'results': {'bindings': final List<Object?> linhas}}
          when r.statusCode == 200) {
        return FotosPorPerto._(_ler(linhas));
      }
      throw const FormatException('resposta fora do formato');
    } on Exception catch (e) {
      registrar('Wikidata: ${motivoDaFalha(e)}');
      return const FotosPorPerto.nenhuma();
    }
  }

  static String _consulta(Area area) =>
      'SELECT DISTINCT (STR(?l) AS ?nome) ?local ?foto {'
      'SERVICE wikibase:around {?i wdt:P625 ?local. '
      'bd:serviceParam wikibase:center '
      '"Point(${area.centro.lng} ${area.centro.lat})"^^geo:wktLiteral; '
      'wikibase:radius "${area.raioMetros / 1000}".} '
      '?i wdt:P18 ?foto; rdfs:label ?l. '
      'FILTER(LANG(?l) IN ("mul","pt","pt-br","en","es","fr","de","it","nl"))}';

  static Map<String, List<_Foto>> _ler(List<Object?> linhas) {
    final porNome = <String, List<_Foto>>{};
    for (final linha in linhas) {
      if (linha case {
        'nome': {'value': final String nome},
        'local': {'value': final String ponto},
        'foto': {'value': final String foto},
      }) {
        final chave = simplificar(nome);
        final local = _local(ponto);
        final arquivo = Uri.tryParse(foto)?.pathSegments.lastOrNull;
        if (chave.isEmpty ||
            local == null ||
            arquivo == null ||
            arquivo.contains('|')) {
          continue;
        }
        (porNome[chave] ??= []).add((local: local, arquivo: 'File:$arquivo'));
      }
    }
    return porNome;
  }

  /// "Point(-46.65 -23.56)": primeiro a longitude.
  static Coordenada? _local(String ponto) {
    final numeros = RegExp(r'^Point\((\S+) (\S+)\)$').firstMatch(ponto);
    final lng = double.tryParse(numeros?[1] ?? '');
    final lat = double.tryParse(numeros?[2] ?? '');
    return lat == null || lng == null ? null : Coordenada(lat, lng);
  }
}
