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
            !(soAbertos && (_abertos.contains(p) || p == 'agora')))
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

  static const _abertos = {'aberto', 'aberta', 'abertos', 'abertas'};
  static const _ligacoes = {'a', 'o', 'de', 'do', 'da', 'e', 'em', 'no', 'na'};
}

const _sinonimos = {
  Categoria.balada: ['balada', 'baladas', 'festa', 'festas', 'dancar'],
  Categoria.bar: ['bar', 'bares', 'beber', 'drinques'],
  Categoria.restaurante: ['restaurante', 'restaurantes', 'comer', 'comida'],
  Categoria.cinema: ['cinema', 'cinemas', 'filme', 'filmes'],
  Categoria.turismo: [
    'ponto',
    'pontos',
    'turistico',
    'turisticos',
    'passeio',
    'turismo',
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
