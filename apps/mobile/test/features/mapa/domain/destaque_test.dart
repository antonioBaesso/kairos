import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/agenda.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/destaque.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

void main() {
  PontoInteresse lugar(String nome, double metros, [int? comecaEmHoras]) =>
      PontoInteresse(
        id: nome,
        nome: nome,
        categoria: Categoria.bar,
        local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
        programacao: [
          if (comecaEmHoras != null)
            Programacao(
              titulo: 'Show',
              descricao: '',
              inicio: noiteDeDomingo.add(Duration(hours: comecaEmHoras)),
              fim: noiteDeDomingo.add(Duration(hours: comecaEmHoras + 2)),
            ),
        ],
      );
  Destaque? em(List<PontoInteresse> l) =>
      destaqueEm(l, ondeEstou, noiteDeDomingo);

  test('o que já acontece mais perto vem antes do que vai começar', () {
    final d = em([
      lugar('logo', 10, 1),
      lugar('longe', 900, -1),
      lugar('perto', 300, -1),
    ])!;
    expect(d.lugar.nome, 'perto');
    expect(d.oQueFazer, isA<Acontecendo>());
  });

  test('sem nada agora, vale o que começa antes', () {
    final d = em([lugar('tarde', 10, 5), lugar('cedo', 900, 2)])!;
    expect(d.lugar.nome, 'cedo');
    expect(d.oQueFazer, isA<EmBreve>());
  });

  test('sem programação informada não há destaque', () {
    expect(em([lugar('a', 10)]), isNull);
    expect(em([]), isNull);
  });
}
