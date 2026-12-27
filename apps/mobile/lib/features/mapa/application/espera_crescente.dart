import 'dart:math';

const _maior = 60;

/// Quanto esperar antes de tentar de novo, depois de [falhas] seguidas: o
/// dobro a cada vez, até um minuto. Parte é sorteada, para os aparelhos não
/// voltarem todos juntos quando o servidor se recupera.
Duration esperaCrescente(int falhas, Random acaso) {
  final segundos = min(_maior, 1 << min(falhas - 1, 6));
  return Duration(
    milliseconds: (segundos * 1000 * (0.5 + acaso.nextDouble() / 2)).round(),
  );
}
