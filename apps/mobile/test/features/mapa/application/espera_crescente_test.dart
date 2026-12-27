import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/application/espera_crescente.dart';

import '../../../apoio/falsos.dart';

void main() {
  test('dobra a cada falha, até um minuto', () {
    expect(
      [
        for (final n in [1, 2, 3, 4, 5, 6, 7, 8, 500])
          esperaCrescente(n, const AcasoFixo(1)).inSeconds,
      ],
      [1, 2, 4, 8, 16, 32, 60, 60, 60],
    );
  });

  test('o sorteio tira no máximo a metade', () {
    expect(
      esperaCrescente(1, const AcasoFixo(0)),
      const Duration(milliseconds: 500),
    );
    expect(esperaCrescente(9, const AcasoFixo(0)), const Duration(seconds: 30));
  });
}
