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
    if (_endereco.hasMatch(t)) {
      return const Erro(
        PedidoInvalido('endereços da internet não são aceitos'),
      );
    }
  }
  return Ok((apelido: nome, texto: corpo));
}

/// Sem o que não se vê: controles, espaços de largura zero e marcas que
/// invertem a direção, úteis só para disfarçar. O U+200D fica: une emojis.
String _limpar(Object? valor) => valor is! String
    ? ''
    : valor
          .replaceAll(RegExp(r'\r\n?'), '\n')
          .replaceAll(
            RegExp(
              '[\u0000-\u0009\u000b-\u001f\u007f-\u009f\u00ad\u061c'
              '\u200b\u200c\u200e\u200f\u2028-\u202e\u2060-\u206f\ufeff]',
            ),
            '',
          )
          .trim();

/// Conta como a pessoa: um emoji simples é um caractere.
bool _cabe(String t, int minimo, int maximo) =>
    t.runes.length >= minimo &&
    t.runes.length <= maximo &&
    RegExp(r'[^\s\u200d\ufe0f]').hasMatch(t);

final _html = RegExp(r'<\s*[/!?]?\s*[a-z][^<]*>|<!--', caseSensitive: false);

/// "Amei.Voltarei" não é endereço; "site.com" e "x.yz/a" são.
final _endereco = RegExp(
  r'\b[a-z][a-z0-9+.-]*://|\bwww\.|'
  r'\b[a-z0-9-]+\.(?:com|net|org|br|io|app|dev|co|info|xyz|ly|gg|tv|shop|'
  r'online|site|link|store|biz)\b|'
  r'\b[a-z0-9-]+\.[a-z]{2,10}/\S',
  caseSensitive: false,
);
