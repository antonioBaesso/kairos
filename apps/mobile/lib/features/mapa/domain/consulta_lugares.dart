import 'package:kairos/core/texto.dart';

import 'horario.dart';
import 'ponto_interesse.dart';

/// O que a pessoa procura: "bar aberto agora", "cinema", "pátio".
///
/// Todas as palavras precisam combinar com o nome ou com a categoria.
final class ConsultaLugares {
  const ConsultaLugares._(
    this.texto,
    this._palavras, {
    required this.soAbertos,
  });

  /// Nulo quando [texto] não pede nada.
  static ConsultaLugares? ler(String texto) {
    final palavras = simplificar(texto)
        .split(RegExp('[^a-z0-9]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final soAbertos = palavras.any(_abertos.contains);
    final uteis = [
      for (final p in palavras)
        if (!_ligacoes.contains(p) &&
            !(soAbertos &&
                (_abertos.contains(p) || p == 'agora' || p == 'now')))
          p,
    ];
    if (uteis.isEmpty && !soAbertos) return null;
    return ConsultaLugares._(texto.trim(), uteis, soAbertos: soAbertos);
  }

  /// Como a pessoa escreveu.
  final String texto;
  final List<String> _palavras;
  final bool soAbertos;

  bool aceita(PontoInteresse lugar, DateTime agora) {
    if (soAbertos && lugar.horario?.situacaoEm(agora) is! Aberto) return false;
    final nome = simplificar(lugar.nome);
    final sinonimos = _sinonimos[lugar.categoria]!;
    return _palavras.every(
      (p) => nome.contains(p) || sinonimos.any((s) => s.startsWith(p)),
    );
  }

  static const _abertos = {'aberto', 'aberta', 'abertos', 'abertas', 'open'};
  static const _ligacoes = {
    ...{'a', 'o', 'de', 'do', 'da', 'e', 'em', 'no', 'na'},
    ...{'the', 'an', 'of', 'and', 'in', 'at', 'on'},
  };
}

/// Nas duas línguas: a pessoa pode escrever em qualquer uma.
const _sinonimos = {
  Categoria.balada: [
    ...['balada', 'baladas', 'festa', 'festas', 'dancar'],
    ...[
      'nightclub',
      'nightclubs',
      'club',
      'clubs',
      'party',
      'dance',
      'dancing',
    ],
  ],
  Categoria.bar: [
    ...['bar', 'bares', 'beber', 'drinques'],
    ...['bars', 'pub', 'pubs', 'drink', 'drinks'],
  ],
  Categoria.restaurante: [
    ...['restaurante', 'restaurantes', 'comer', 'comida'],
    ...['restaurant', 'restaurants', 'eat', 'food', 'dinner', 'lunch'],
  ],
  Categoria.cinema: [
    ...['cinema', 'cinemas', 'filme', 'filmes'],
    ...['movie', 'movies', 'film', 'films'],
  ],
  Categoria.turismo: [
    'ponto',
    'pontos',
    'turistico',
    'turisticos',
    'passeio',
    'turismo',
    ...['attraction', 'attractions', 'sights', 'sightseeing', 'landmark'],
  ],
};

/// As categorias que uma frase menciona: "onde comer uma pizza?" fala de
/// restaurante. Vazio quando ela não diz.
Set<Categoria> categoriasCitadas(String frase) {
  final palavras = simplificar(frase).split(RegExp('[^a-z0-9]+')).toSet();
  return {
    for (final MapEntry(key: categoria, value: nomes) in _sinonimos.entries)
      if (nomes.any(palavras.contains)) categoria,
  };
}

/// A frase pede algo que os lugares do mapa não dizem: sauna ou público LGBT.
bool pedeForaDoMapa(String frase) => simplificar(frase).contains(
  RegExp(
    r'\b(saunas?|gays?|gls|lgbt\w*|queer|lesbic\w*|lesbian\w*|homosse\w*|homosex\w*)\b',
  ),
);

/// "hoje à noite", "tonight" ou "this evening".
bool falaDaNoite(String frase) =>
    simplificar(frase).contains(RegExp('noite|night|evening'));
