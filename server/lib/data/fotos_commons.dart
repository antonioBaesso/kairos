import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../domain/ponto.dart';
import 'pedido_externo.dart';
import 'texto_externo.dart';

typedef FotoLivre = ({String endereco, CreditoFoto credito});

/// Fotos de licença livre do Wikimedia Commons, com o crédito que elas exigem.
final class FotosDoCommons {
  const FotosDoCommons({
    required this._cliente,
    required this.registrar,
    this.prazo = const Duration(seconds: 5),
  });

  final http.Client _cliente;
  final Registrar registrar;

  /// Para todos os pedidos juntos: a foto não pode atrasar os lugares.
  final Duration prazo;

  /// O limite da API por pedido.
  static const _porPedido = 50;

  /// Um tamanho que o Wikimedia já deixa pronto.
  static const _largura = '500';

  static const _tipos = {'image/jpeg', 'image/png', 'image/webp'};

  /// Referência do OpenStreetMap a uma foto: um item do Wikidata ("Q123") ou o
  /// próprio arquivo ("File:Praça.jpg"). Nulo se não houver.
  static String? referencia(Map<String, Object?> marcas) {
    if (marcas['wikimedia_commons'] case final String arquivo
        when arquivo.startsWith('File:') && !arquivo.contains('|')) {
      return _titulo(arquivo);
    }
    return item(marcas);
  }

  /// O item do Wikidata a que o OpenStreetMap liga o lugar ("Q123").
  static String? item(Map<String, Object?> marcas) =>
      switch (marcas['wikidata']) {
        final String item when RegExp(r'^Q\d+$').hasMatch(item) => item,
        _ => null,
      };

  /// As fotos achadas, por referência. O que falhar fica de fora: lugar sem
  /// foto continua valendo.
  Future<Map<String, FotoLivre>> procurar(Iterable<String> referencias) async {
    final fotos = <String, FotoLivre>{};
    final passou = Stopwatch()..start();
    Future<List<Object?>> paginas(
      String servidor,
      List<String> titulos,
      Map<String, String> pedido,
    ) async {
      final r = await pedirForaComPrazo(
        _cliente,
        'GET',
        Uri.https(servidor, '/w/api.php', {
          'action': 'query',
          'format': 'json',
          'formatversion': '2',
          'titles': titulos.join('|'),
          ...pedido,
        }),
        prazo: prazo - passou.elapsed,
      );
      if (jsonDecode(utf8.decode(r.bodyBytes))
          case {'query': {'pages': final List<Object?> paginas}}
          when r.statusCode == 200) {
        return paginas;
      }
      throw const FormatException('resposta fora do formato');
    }

    try {
      for (final lote in _lotes(referencias.toSet().toList())) {
        // Arquivo do Commons -> referências que levam a ele
        final arquivos = <String, List<String>>{
          for (final r in lote)
            if (r.startsWith('File:')) r: [r],
        };
        final itens = [
          for (final r in lote)
            if (!r.startsWith('File:')) r,
        ];
        if (itens.isNotEmpty) {
          for (final p in await paginas('www.wikidata.org', itens, const {
            'prop': 'pageimages',
            'piprop': 'name',
            'pilimit': '$_porPedido',
          })) {
            if (p case {
              'title': final String item,
              'pageimage': final String arquivo,
            }) {
              (arquivos[_titulo('File:$arquivo')] ??= []).add(item);
            }
          }
        }
        if (arquivos.isEmpty) continue;
        for (final p in await paginas(
          'commons.wikimedia.org',
          arquivos.keys.toList(),
          const {
            'prop': 'imageinfo',
            'iiprop': 'url|mime|extmetadata',
            'iiurlwidth': _largura,
            'iiextmetadatafilter': 'Artist|LicenseShortName',
          },
        )) {
          if (_ler(p) case (final titulo, final foto)?) {
            for (final r in arquivos[titulo] ?? const <String>[]) {
              fotos[r] = foto;
            }
          }
        }
      }
    } on Exception catch (e) {
      registrar('Wikimedia: ${motivoDaFalha(e)}');
    }
    return fotos;
  }

  static Iterable<List<String>> _lotes(List<String> tudo) sync* {
    for (var i = 0; i < tudo.length; i += _porPedido) {
      yield tudo.skip(i).take(_porPedido).toList();
    }
  }

  static String _titulo(String arquivo) => arquivo.replaceAll('_', ' ').trim();

  /// Nulo quando falta o que a licença pede para mostrar a foto.
  static (String, FotoLivre)? _ler(Object? pagina) {
    if (pagina case {
      'title': final String titulo,
      'imageinfo': [
        {
          'thumburl': final String miniatura,
          'descriptionurl': final String descricao,
          'mime': final String tipo,
          'extmetadata': final Map<String, Object?> dados,
        },
        ...,
      ],
    }) {
      final licenca = _texto(dados['LicenseShortName']);
      final autor = _texto(dados['Artist']);
      final semAutor =
          licenca != null &&
          RegExp(
            '^(CC0|Public domain)',
            caseSensitive: false,
          ).hasMatch(licenca);
      final foto = _doWikimedia(miniatura);
      final origem = _doWikimedia(descricao);
      if (licenca == null ||
          (autor == null && !semAutor) ||
          foto == null ||
          origem == null ||
          !_tipos.contains(tipo)) {
        return null;
      }
      return (
        titulo,
        (
          // Depois do "?" só vem a origem do pedido
          endereco: foto.split('?').first,
          credito: CreditoFoto(autor: autor, licenca: licenca, pagina: origem),
        ),
      );
    }
    return null;
  }

  static String? _doWikimedia(String endereco) {
    final uri = Uri.tryParse(endereco);
    return uri != null &&
            uri.isScheme('https') &&
            uri.host.endsWith('.wikimedia.org')
        ? endereco
        : null;
  }

  /// O Commons responde em HTML, às vezes com um trecho escondido repetido.
  static String? _texto(Object? campo) {
    if (campo case {'value': final String html}) {
      return textoExterno(
        html
            .replaceAll(
              RegExp(r'<(\w+)[^>]*display:\s*none[^>]*>.*?</\1>', dotAll: true),
              '',
            )
            .replaceAll(RegExp('<[^>]*>'), ' ')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&#39;', "'")
            .replaceAll('&#039;', "'")
            .replaceAll(RegExp('&nbsp;|&#160;'), ' ')
            .replaceAll('&amp;', '&')
            .replaceAll(RegExp(r'\s+(?=[,.;)])'), ''),
        maximo: 80,
      );
    }
    return null;
  }
}
