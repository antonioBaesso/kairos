import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/viagens.dart';

const _semEspaco = FalhaFavoritos('sem espaço');

void main() {
  late FavoritosFalsos aparelho;
  late ProviderContainer container;
  var filtro = const FiltroLugares();

  MeusFavoritos favoritos() => container.read(meusFavoritosProvider.notifier);
  List<Favorito> todos() =>
      (container.read(meusFavoritosProvider) as FavoritosProntos).todos;
  List<Favorito>? visiveis() => container.read(favoritosVisiveisProvider);

  void abrir() {
    container = ProviderContainer(
      overrides: [
        repositorioFavoritosProvider.overrideWithValue(aparelho),
        contextoFavoritosProvider.overrideWith(
          (ref) => (filtro: filtro, demonstracao: true, centro: ondeEstou),
        ),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(meusFavoritosProvider, (_, _) {})
      ..listen(coracaoProvider, (_, _) {});
  }

  setUp(() {
    aparelho = FavoritosFalsos();
    filtro = const FiltroLugares();
  });

  test('adiciona sem duplicar, tira, e grava as duas coisas', () async {
    abrir();
    await favoritos().adicionar(enseada, ficticio: true);
    await favoritos().adicionar(enseada, ficticio: true);
    expect(aparelho.guardados, [enseadaFavorita]);
    // O mesmo id em outra fonte é outro lugar
    const real = PontoInteresse(
      id: 'osm-1',
      nome: 'Bar',
      categoria: Categoria.bar,
      local: ondeEstou,
    );
    await favoritos().adicionar(real, ficticio: false);
    await favoritos().adicionar(real, ficticio: true);
    expect(todos(), hasLength(3));
    await favoritos().tirar((fonte: 'demo', id: 'osm-1'));
    await favoritos().tirar(enseadaFavorita.chave);
    expect(aparelho.guardados.single.chave, (fonte: 'osm', id: 'osm-1'));
    expect(todos(), aparelho.guardados);
  });

  test('muda na hora e, se não gravar, desfaz com mensagem', () async {
    abrir();
    await pumpEventQueue();
    final espera = aparelho.espera = Completer<void>();
    final marcou = container
        .read(coracaoProvider.notifier)
        .marcar(enseada, ficticio: true, favorito: true);
    await pumpEventQueue();
    expect(todos(), [enseadaFavorita]);
    aparelho.falha = _semEspaco;
    espera.complete();
    await marcou;
    expect(todos(), isEmpty);
    expect(container.read(coracaoProvider), _semEspaco);

    aparelho.falha = null;
    await container
        .read(coracaoProvider.notifier)
        .marcar(enseada, ficticio: true, favorito: true);
    expect(todos(), [enseadaFavorita]);
    expect(container.read(coracaoProvider), isNull);
    await container
        .read(coracaoProvider.notifier)
        .marcar(enseada, ficticio: true, favorito: false);
    expect(aparelho.guardados, isEmpty);
  });

  test('duas mudanças seguidas: uma não apaga a outra', () async {
    abrir();
    final espera = aparelho.espera = Completer<void>();
    final uma = favoritos().adicionar(enseada, ficticio: true);
    final outra = favoritos().adicionar(clubeAdulto.ponto, ficticio: true);
    espera.complete();
    await Future.wait([uma, outra]);
    expect(aparelho.guardados, [enseadaFavorita, clubeAdulto]);
  });

  test('uma gravação que quebra desfaz e não trava as próximas', () async {
    abrir();
    await pumpEventQueue();
    final espera = aparelho.espera = Completer<void>();
    final uma = favoritos().adicionar(enseada, ficticio: true);
    espera.completeError(StateError('defeito'));
    await expectLater(uma, throwsStateError);
    expect(todos(), isEmpty);
    aparelho.espera = null;
    await favoritos().adicionar(enseada, ficticio: true);
    expect(todos(), hasLength(1));
  });

  test('tocar antes de terminar a leitura não perde o que havia', () async {
    aparelho
      ..guardados = [clubeAdulto]
      ..leitura = Completer<void>();
    abrir();
    final marcou = favoritos().adicionar(enseada, ficticio: true);
    expect(container.read(meusFavoritosProvider), isA<FavoritosCarregando>());
    expect(visiveis(), isNull);
    aparelho.leitura!.complete();
    await marcou;
    expect(aparelho.guardados, [clubeAdulto, enseadaFavorita]);
  });

  test('sem conseguir ler, não grava por cima; tentar de novo lê', () async {
    aparelho
      ..guardados = [enseadaFavorita]
      ..falha = _semEspaco;
    abrir();
    await pumpEventQueue();
    expect(
      container.read(meusFavoritosProvider),
      isA<FavoritosIndisponiveis>(),
    );
    aparelho.falha = null;
    final gravou = await favoritos().adicionar(
      clubeAdulto.ponto,
      ficticio: true,
    );
    expect(gravou, const Erro<void>(_semEspaco));
    expect(aparelho.guardados, [enseadaFavorita]);
    await favoritos().tentarDeNovo();
    expect(todos(), [enseadaFavorita]);
  });

  test('o adulto escondido continua guardado e volta ao religar', () async {
    aparelho.guardados = [enseadaFavorita, clubeAdulto];
    abrir();
    await pumpEventQueue();
    expect(visiveis(), [enseadaFavorita]);
    await favoritos().tirar(enseadaFavorita.chave);
    expect(aparelho.guardados, [clubeAdulto]);
    expect(visiveis(), isEmpty);
    filtro = const FiltroLugares(adultos: true);
    container.invalidate(contextoFavoritosProvider);
    expect(visiveis(), [clubeAdulto]);
  });
}
