import '../core/result.dart';

const tamanhoDoComentario = 500;

typedef TextoPublico = ({String apelido, String texto});

/// O que vai aparecer para todo mundo: texto puro, sem HTML nem endereços.
Result<TextoPublico> lerTextoPublico(Object? apelido, Object? texto) {
  final nome = _limpar(apelido).replaceAll(RegExp(r'\s+'), ' ');
  final corpo = _limpar(texto).replaceAll(RegExp(r'\n{3,}'), '\n\n');
  if (!_cabe(nome, 2, 30)) {
    return const Erro(
      PedidoInvalido('apelido deve ser um texto de 2 a 30 caracteres'),
    );
  }
  if (!_cabe(corpo, 1, tamanhoDoComentario)) {
    return const Erro(
      PedidoInvalido('texto deve ter de 1 a $tamanhoDoComentario caracteres'),
    );
  }
  for (final t in [nome, corpo]) {
    if (_html.hasMatch(t)) {
      return const Erro(PedidoInvalido('HTML não é aceito'));
    }
    if (_temEndereco(t)) {
      return const Erro(
        PedidoInvalido('endereços da internet não são aceitos'),
      );
    }
  }
  return Ok((apelido: nome, texto: corpo));
}

/// Sem o que não se vê: controles, espaços e letras invisíveis, marcas que
/// invertem a direção e meio caractere. Servem para disfarçar, e meio caractere
/// o banco nem guarda. O U+200D fica: une emojis.
String _limpar(Object? valor) => valor is! String
    ? ''
    : valor
          .replaceAll(RegExp(r'\r\n?'), '\n')
          .replaceAll('\t', ' ')
          .replaceAll(_invisiveis, '')
          .trim();

final _invisiveis = RegExp(
  r'[\u0000-\u0009\u000b-\u001f\u007f-\u009f\u00ad\u034f\u061c\u115f\u1160'
  r'\u17b4\u17b5\u180e\u200b\u200c\u200e\u200f\u2028-\u202e\u2060-\u206f'
  r'\u2800\u3164\ud800-\udfff\ufeff\uffa0\u{e0000}-\u{e007f}]',
  unicode: true,
);

/// Conta como a pessoa: um emoji simples é um caractere.
bool _cabe(String t, int minimo, int maximo) =>
    t.runes.length >= minimo &&
    t.runes.length <= maximo &&
    RegExp(r'[\p{L}\p{N}\p{P}\p{S}]', unicode: true).hasMatch(t);

/// Só marcas que existem: "x<y e y>z" é uma comparação.
final _html = RegExp(
  r'<(?:!--|!doctype|/?(?:script|style|iframe|img|svg|object|embed|video|audio|'
  r'link|meta|form|input|button|base)\b)|'
  r'</?(?:a|abbr|b|big|br|center|code|div|em|font|h[1-6]|hr|html|body|head|i|'
  r'li|ol|p|pre|s|small|span|strong|sub|sup|table|td|th|tr|u|ul)'
  r'(?:\s[^>]*)?/?>',
  caseSensitive: false,
);

/// Um endereço, até com o ponto disfarçado.
bool _temEndereco(String texto) {
  final t = texto
      .replaceAll('\u200d', '')
      .replaceAll(RegExp('[\u2024\u3002\uff0e\uff61]'), '.');
  return _comEsquema.hasMatch(t) ||
      _dominios.allMatches(t).any((m) {
        final fim = m[1]!;
        // "Recomendo.Com certeza" é falta de espaço, não endereço
        final minusculas = fim.toLowerCase();
        if (fim != minusculas && fim != fim.toUpperCase()) return false;
        if (_certos.contains(minusculas)) return true;
        // "gostei.me atenderam" também
        final depois = t.substring(m.end);
        return _duvidosos.contains(minusculas) &&
            RegExp(r'^(?:/|[ .!]*(?:\n|$))').hasMatch(depois);
      });
}

final _comEsquema = RegExp(
  r'\b[a-z][a-z0-9+.-]*://|\bwww\.|\b(?:wa|t)\.me\b',
  caseSensitive: false,
);

final _dominios = RegExp(
  r'[\p{L}\p{N}-]\.(\p{L}{2,10})(?![\p{L}\p{N}])',
  unicode: true,
);

const _certos = {
  ...{'com', 'net', 'org', 'br', 'io', 'app', 'dev', 'co', 'info', 'xyz'},
  ...{'ly', 'gg', 'tv', 'biz', 'uk', 'eu'},
};

/// Também são palavras: só valem seguidos de `/` ou no fim da linha.
const _duvidosos = {
  ...{'pt', 'me', 'de', 'es', 'us', 'ai', 'to', 'in', 'is', 'it', 'cc', 'top'},
  ...{'club', 'site', 'link', 'online', 'store', 'shop', 'live', 'vip'},
};
