import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';

void main() {
  const cidades = CidadesEmbutidas();
  List<String> nomes(String busca) => [
    for (final c in cidades.buscar(busca)) c.nome,
  ];

  test('busca sem se importar com acento, maiúscula ou espaço', () {
    expect(nomes('sao paulo'), ['São Paulo']);
    expect(nomes('  BRASÍLIA '), ['Brasília']);
    expect(nomes('toquio'), ['Tóquio']);
  });

  test('busca também pela região', () {
    expect(nomes('portugal'), unorderedEquals(['Lisboa', 'Porto']));
  });

  test('vazio mostra todas; desconhecida, nenhuma', () {
    expect(nomes('').length, greaterThan(40));
    expect(nomes('xyz'), isEmpty);
  });

  test('coordenadas são válidas e os nomes não se repetem', () {
    final todas = cidades.buscar('');
    for (final c in todas) {
      expect(c.centro.lat, inInclusiveRange(-90, 90), reason: c.nome);
      expect(c.centro.lng, inInclusiveRange(-180, 180), reason: c.nome);
    }
    expect({for (final c in todas) c.nomeCompleto}, hasLength(todas.length));
  });
}
