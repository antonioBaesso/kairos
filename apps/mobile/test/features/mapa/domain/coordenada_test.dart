import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';

void main() {
  const saoPaulo = Coordenada(-23.5505, -46.6333);
  const rio = Coordenada(-22.9068, -43.1729);

  test('distâncias entre pares conhecidos', () {
    expect(saoPaulo.distanciaAte(rio), closeTo(360700, 1500));
    expect(
      const Coordenada(
        51.5007,
        -0.1246,
      ).distanciaAte(const Coordenada(48.8584, 2.2945)),
      closeTo(340500, 1500),
    );
    expect(saoPaulo.distanciaAte(saoPaulo), 0);
  });

  test('direção em graus a partir do norte, no sentido horário', () {
    const origem = Coordenada(-23.55, -46.63);
    for (final (destino, graus) in [
      (const Coordenada(-23.54, -46.63), 0.0),
      (const Coordenada(-23.55, -46.62), 90.0),
      (const Coordenada(-23.56, -46.63), 180.0),
      (const Coordenada(-23.55, -46.64), 270.0),
    ]) {
      expect(origem.direcaoAte(destino), closeTo(graus, 0.01));
    }
    expect(saoPaulo.direcaoAte(rio), closeTo(79.3, 0.5));
  });

  test('atravessa a linha de data pelo caminho curto', () {
    const oeste = Coordenada(0, 179.9), leste = Coordenada(0, -179.9);
    expect(oeste.distanciaAte(leste), closeTo(22239, 10));
    expect(oeste.direcaoAte(leste), closeTo(90, 0.01));
  });
}
