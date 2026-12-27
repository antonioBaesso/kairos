import 'package:server/domain/coordenada.dart';
import 'package:test/test.dart';

void main() {
  test('distância entre São Paulo e Rio de Janeiro', () {
    const sp = Coordenada(-23.5505, -46.6333);
    const rio = Coordenada(-22.9068, -43.1729);
    expect(sp.distanciaAte(rio), closeTo(360700, 1500));
    expect(rio.distanciaAte(sp), closeTo(sp.distanciaAte(rio), 0.001));
  });

  test('atravessa a linha de data pelo caminho curto', () {
    expect(
      const Coordenada(0, 179.9).distanciaAte(const Coordenada(0, -179.9)),
      closeTo(22239, 10),
    );
  });

  test('mesmo ponto dá zero', () {
    expect(const Coordenada(10, 20).distanciaAte(const Coordenada(10, 20)), 0);
  });
}
