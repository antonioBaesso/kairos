import '../core/texto.dart';

/// A imagem que a página publica para representá-la quando alguém compartilha
/// o link. Nula se a página não falar de [nome] ou se a imagem parecer uma
/// marca, e não uma foto.
Uri? imagemDaPagina(String html, Uri pagina, String nome) {
  final dados = _dados(html);
  final titulo = _titulo.firstMatch(html)?[1] ?? '';
  final sobre = [
    titulo,
    dados['og:title'] ?? '',
    dados['og:site_name'] ?? '',
    pagina.host,
  ].map((t) => _junto(_semCodigos(t)));
  final procurado = _junto(nome);
  // Nome curto demais aparece em qualquer página
  if (procurado.length < 4 || !sobre.any((t) => t.contains(procurado))) {
    return null;
  }
  final endereco =
      dados['og:image:secure_url'] ??
      dados['og:image'] ??
      dados['og:image:url'] ??
      dados['twitter:image'];
  if (endereco == null || endereco.trim().isEmpty) return null;
  final uri = Uri.tryParse(_semCodigos(endereco).trim().replaceAll(' ', '%20'));
  if (uri == null) return null;
  var imagem = pagina.resolveUri(uri);
  // O celular não abre imagem sem conexão segura
  if (imagem.isScheme('http')) imagem = imagem.replace(scheme: 'https');
  return imagem.isScheme('https') &&
          imagem.host.contains('.') &&
          imagem.userInfo.isEmpty &&
          '$imagem'.length <= 1000 &&
          !deOutraEmpresa(imagem) &&
          !_marca.hasMatch(imagem.path.toLowerCase())
      ? imagem
      : null;
}

/// Redes sociais e guias: a página não é do lugar, e as imagens vencem.
bool deOutraEmpresa(Uri endereco) => _outras.hasMatch(endereco.host);

final _outras = RegExp(
  r'(^|\.)(instagram|cdninstagram|facebook|fb|fbcdn|twitter|x|tiktok|youtube|'
  r'linktr|wa|whatsapp|google|goo|tripadvisor|ifood|booking|yelp|wikipedia)'
  r'\.(com|net|ee|me|gl|org|com\.br|nl)$',
);
final _marca = RegExp('logo|favicon|icon|placeholder|default|avatar|selo');
final _titulo = RegExp('<title[^>]*>([^<]*)</title>', caseSensitive: false);
final _meta = RegExp(r'<meta\b[^>]*>', caseSensitive: false);
final _chave = RegExp(
  r'''\b(?:property|name)\s*=\s*["']([^"']+)["']''',
  caseSensitive: false,
);
final _valor = RegExp(
  r'''\bcontent\s*=\s*(?:"([^"]*)"|'([^']*)')''',
  caseSensitive: false,
);

Map<String, String> _dados(String html) {
  final dados = <String, String>{};
  for (final m in _meta.allMatches(html)) {
    final chave = _chave.firstMatch(m[0]!)?[1]?.toLowerCase();
    final valor = _valor.firstMatch(m[0]!);
    if (chave != null && valor != null) {
      dados.putIfAbsent(chave, () => valor[1] ?? valor[2]!);
    }
  }
  return dados;
}

/// "Café d'Ávila" e "cafedavila.com.br" precisam combinar.
String _junto(String texto) => simplificar(texto).replaceAll(' ', '');

String _semCodigos(String texto) => texto
    .replaceAllMapped(RegExp('&#(x?)([0-9a-fA-F]{1,6});'), (m) {
      final codigo = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
      return codigo == null || codigo > 0x10ffff
          ? ''
          : String.fromCharCode(codigo);
    })
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&');

/// Foto de verdade tem tamanho e proporção de foto. Imagem quadrada, em geral,
/// é logotipo.
bool pareceFoto(List<int> inicio) {
  if (tamanhoDaImagem(inicio) case (final largura, final altura)?) {
    final proporcao = largura / altura;
    return largura >= 600 &&
        altura >= 400 &&
        proporcao >= 0.6 &&
        proporcao <= 2.1 &&
        (proporcao - 1).abs() > 0.05;
  }
  return false;
}

/// Largura e altura lidas do começo de um JPEG ou WebP. Nulo para o resto: PNG
/// e SVG quase sempre são desenhos.
(int, int)? tamanhoDaImagem(List<int> b) {
  bool texto(int onde, String t) =>
      b.length >= onde + t.length &&
      String.fromCharCodes(b.skip(onde).take(t.length)) == t;
  if (b.length > 4 && b[0] == 0xff && b[1] == 0xd8) return _jpeg(b);
  if (b.length < 30 || !texto(0, 'RIFF') || !texto(8, 'WEBP')) return null;
  if (texto(12, 'VP8X')) {
    return (
      1 + (b[24] | b[25] << 8 | b[26] << 16),
      1 + (b[27] | b[28] << 8 | b[29] << 16),
    );
  }
  if (texto(12, 'VP8L')) {
    final bits = b[21] | b[22] << 8 | b[23] << 16 | b[24] << 24;
    return (1 + (bits & 0x3fff), 1 + (bits >> 14 & 0x3fff));
  }
  if (texto(12, 'VP8 ')) {
    return ((b[26] | b[27] << 8) & 0x3fff, (b[28] | b[29] << 8) & 0x3fff);
  }
  return null;
}

(int, int)? _jpeg(List<int> b) {
  var i = 2;
  while (i + 9 < b.length) {
    if (b[i] != 0xff) return null;
    final marca = b[i + 1];
    if (marca == 0xff) {
      i++;
      continue;
    }
    final quadro =
        marca >= 0xc0 &&
        marca <= 0xcf &&
        marca != 0xc4 &&
        marca != 0xc8 &&
        marca != 0xcc;
    if (quadro) return (b[i + 7] << 8 | b[i + 8], b[i + 5] << 8 | b[i + 6]);
    i += 2 + (b[i + 2] << 8 | b[i + 3]);
  }
  return null;
}
