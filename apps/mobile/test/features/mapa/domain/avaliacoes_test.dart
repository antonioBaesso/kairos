import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/domain/avaliacoes.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

void main() {
  final cidades = const CidadesEmbutidas().buscar('');
  Uri pagina(
    String nome,
    Categoria categoria, {
    Coordenada local = const Coordenada(-23.5431, -46.6393),
    String? endereco,
  }) => paginaDeAvaliacoes(
    PontoInteresse(
      id: nome,
      nome: nome,
      categoria: categoria,
      local: local,
      endereco: endereco,
    ),
    cidades,
  );
  String? busca(Uri u) => u.queryParameters['query'];

  test('sem endereço, usa o tipo e a cidade, e não as coordenadas', () {
    expect(
      busca(pagina('Trackers', Categoria.balada)),
      'Trackers balada, São Paulo',
    );
    expect(
      busca(pagina('Catedral da Sé', Categoria.turismo)),
      'Catedral da Sé, São Paulo',
    );
  });

  test('com endereço, a cidade entra uma vez só', () {
    expect(
      busca(pagina('Bar', Categoria.bar, endereco: 'Rua Augusta, 100')),
      'Bar, Rua Augusta, 100, São Paulo',
    );
    expect(
      busca(pagina('Bar', Categoria.bar, endereco: 'Rua A · São Paulo')),
      'Bar, Rua A · São Paulo',
    );
  });

  test('não repete o tipo que já está no nome', () {
    expect(busca(pagina('Bar Brahma', Categoria.bar)), 'Bar Brahma, São Paulo');
  });

  test('na cidade vizinha, usa o endereço e não a cidade grande', () {
    final u = pagina(
      "D'Brescia",
      Categoria.restaurante,
      local: const Coordenada(-23.6939, -46.565),
      endereco: 'Rua Carlos Olavo Vicentini, 77 · Planalto',
    );
    expect(
      u.pathSegments[2],
      "D'Brescia restaurante, Rua Carlos Olavo Vicentini, 77 · Planalto",
    );
    expect(u.pathSegments.last, '@-23.6939,-46.565,17z');
  });

  test('longe das cidades conhecidas, centra o mapa no lugar', () {
    final u = pagina(
      'Casa A/B',
      Categoria.bar,
      local: const Coordenada(-10.5, -60.25),
    );
    expect(u.pathSegments, [
      'maps',
      'search',
      'Casa A/B bar',
      '@-10.5,-60.25,17z',
    ]);
  });
}
