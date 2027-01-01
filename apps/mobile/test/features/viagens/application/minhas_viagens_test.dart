import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

void main() {
  late ViagensFalsas aparelho;
  late ProviderContainer container;

  MinhasViagens viagens() => container.read(minhasViagensProvider.notifier);
  List<Viagem> lista() =>
      (container.read(minhasViagensProvider) as ViagensProntas).viagens;

  Future<void> abrir() async {
    container = ProviderContainer(
      overrides: [
        repositorioViagensProvider.overrideWithValue(aparelho),
        relogioProvider.overrideWithValue(RelogioParado(noiteDeDomingo)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(minhasViagensProvider, (_, _) {});
    await pumpEventQueue();
  }

  setUp(() => aparelho = ViagensFalsas());

  test('cria, edita e apaga, em ordem de data', () async {
    await abrir();
    await viagens().salvar(criarViagem('b'));
    await viagens().salvar(
      criarViagem('a', inicio: (ano: 2027, mes: 1, dia: 2)),
    );
    expect(lista().map((v) => v.id), ['a', 'b']);
    await viagens().salvar(criarViagem('b', nome: 'Outro nome'));
    expect(lista().map((v) => v.nome), ['a', 'Outro nome']);
    await viagens().apagar('a');
    expect(lista().map((v) => v.id), ['b']);
    expect(aparelho.guardadas, lista());
  });

  test('pronto espera a leitura', () async {
    aparelho.guardadas = [criarViagem('a')];
    unawaited(abrir());
    expect(container.read(minhasViagensProvider), isNot(isA<ViagensProntas>()));
    await viagens().pronto();
    expect(lista().single.id, 'a');
  });

  test('editar não perde os lugares, nem um guardado há pouco', () async {
    aparelho.guardadas = [criarViagem('a')];
    await abrir();
    final guardou = viagens().guardarLugar('a', enseadaGuardada);
    await viagens().salvar(criarViagem('a', nome: 'Outro nome'));
    await guardou;
    expect(lista().single.nome, 'Outro nome');
    expect(lista().single.tem(enseada), isTrue);
  });

  test('guarda e tira lugares só da viagem pedida', () async {
    aparelho.guardadas = [criarViagem('a'), criarViagem('b')];
    await abrir();
    await viagens().guardarLugar('b', enseadaGuardada);
    expect([for (final v in lista()) v.tem(enseada)], [false, true]);
    await viagens().tirarLugar('b', enseada);
    expect([for (final v in lista()) v.tem(enseada)], [false, false]);
  });

  test('duas mudanças seguidas: uma não apaga a outra', () async {
    await abrir();
    final espera = aparelho.espera = Completer<void>();
    final uma = viagens().salvar(criarViagem('a'));
    final outra = viagens().salvar(criarViagem('b'));
    await pumpEventQueue();
    expect(lista(), isEmpty);
    espera.complete();
    await Future.wait([uma, outra]);
    expect(aparelho.guardadas, hasLength(2));
  });

  test('se não gravou, a tela não finge que gravou', () async {
    await abrir();
    aparelho.falha = const FalhaViagem('sem espaço');
    expect(await viagens().salvar(criarViagem('a')), isA<Erro<void>>());
    expect(lista(), isEmpty);
    aparelho.falha = null;
    expect(await viagens().salvar(criarViagem('a')), isA<Ok<void>>());
    expect(lista(), hasLength(1));
  });

  test('uma gravação que quebra não trava as próximas', () async {
    await abrir();
    final espera = aparelho.espera = Completer<void>();
    final uma = viagens().salvar(criarViagem('a'));
    espera.completeError(StateError('defeito'));
    await expectLater(uma, throwsStateError);
    aparelho.espera = null;
    expect(await viagens().salvar(criarViagem('b')), isA<Ok<void>>());
    expect(lista().map((v) => v.id), ['b']);
  });

  test('sem conseguir ler, não grava por cima; tentar de novo lê', () async {
    aparelho
      ..guardadas = [criarViagem('a')]
      ..falha = const FalhaViagem('estragado');
    await abrir();
    expect(container.read(minhasViagensProvider), isA<ViagensIndisponiveis>());
    aparelho.falha = null;
    expect(await viagens().salvar(criarViagem('b')), isA<Erro<void>>());
    expect(aparelho.guardadas, [criarViagem('a')]);
    await viagens().tentarDeNovo();
    expect(lista(), [criarViagem('a')]);
  });
}
