import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';

void main() {
  late ProviderContainer container;
  EstadoLugares estado() => container.read(lugaresNoMapaProvider);

  Future<void> iniciar(LugaresFalsos lugares, [LocalizacaoFalsa? local]) async {
    container = ProviderContainer.test(
      overrides: [
        servicoLocalizacaoProvider.overrideWithValue(
          local ?? LocalizacaoFalsa(),
        ),
        repositorioLugaresProvider.overrideWithValue(lugares),
      ],
    )..listen(lugaresNoMapaProvider, (_, _) {});
    expect(estado(), isA<LugaresCarregando>());
    await pumpEventQueue();
  }

  const bar = PontoInteresse(
    id: 'bar',
    nome: 'Bar',
    categoria: Categoria.bar,
    local: ondeEstou,
  );

  test('busca em volta de onde a pessoa está', () async {
    final lugares = LugaresFalsos(const [bar]);
    await iniciar(lugares);
    expect(lugares.conectadosEm, [ondeEstou]);
    expect((estado() as LugaresProntos).dados.lugares, const [bar]);
  });

  test('sem local, não pede nada', () async {
    final lugares = LugaresFalsos();
    await iniciar(lugares, LocalizacaoFalsa(ligado: false));
    expect(lugares.conectadosEm, isEmpty);
  });

  test('falha fica visível e dá para tentar de novo', () async {
    final lugares = LugaresFalsos(const [bar]);
    final boa = lugares.resposta;
    lugares.resposta = const Erro(FalhaLugares('Fora do ar'));
    await iniciar(lugares);
    expect((estado() as LugaresIndisponiveis).falha.mensagem, 'Fora do ar');

    lugares.resposta = boa;
    container.read(lugaresNoMapaProvider.notifier).tentarDeNovo();
    expect(estado(), isA<LugaresCarregando>());
    await pumpEventQueue();
    expect(estado(), isA<LugaresProntos>());
  });

  test('resposta do lugar anterior não aparece no novo', () async {
    final lugares = LugaresFalsos(const [bar])..espera = Completer<void>();
    await iniciar(lugares);
    final antiga = lugares.espera!;

    final rio = const CidadesEmbutidas().buscar('rio de janeiro').single;
    lugares.espera = Completer<void>();
    container.read(localAtualProvider.notifier).escolherCidade(rio);
    await pumpEventQueue();
    antiga.complete();
    await pumpEventQueue();
    expect(estado(), isA<LugaresCarregando>());

    lugares.espera!.complete();
    await pumpEventQueue();
    expect(estado(), isA<LugaresProntos>());
    expect(lugares.conectadosEm, [ondeEstou, rio.centro]);
  });
}
