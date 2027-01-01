import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/features/voz/application/ditado.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/voz.dart';

void main() {
  late VozFalsa voz;
  late ProviderContainer container;
  final provider = ditadoProvider(UsoDaVoz.busca);

  EstadoDitado estado() => container.read(provider);
  Ditado ditado() => container.read(provider.notifier);
  MotivoSemVoz motivo() =>
      ((estado() as DitadoFalhou).falha as FalhaVoz).motivo;

  Future<ProviderSubscription<EstadoDitado>> abrir() async {
    final folha = container.listen(provider, (_, _) {});
    await pumpEventQueue();
    return folha;
  }

  setUp(() {
    idiomaAtual = Idioma.portugues;
    voz = VozFalsa();
    container = ProviderContainer(
      overrides: [servicoDeVozProvider.overrideWithValue(voz)],
    );
    addTearDown(container.dispose);
  });

  test('explica antes do pedido do sistema, e só então grava', () async {
    voz.permitida = false;
    await abrir();
    expect(estado(), isA<DitadoExplicando>());
    expect(voz.pedidos, 0);
    expect(voz.gravando, isFalse);
    await ditado().continuar();
    expect(voz.pedidos, 1);
    expect(estado(), isA<DitadoOuvindo>());
  });

  test('com permissão, ouve direto e mostra o que foi dito', () async {
    await abrir();
    expect(voz.ouviu, [(Idioma.portugues, UsoDaVoz.busca)]);
    voz.dizer('bar');
    await pumpEventQueue();
    expect((estado() as DitadoOuvindo).texto, 'bar');
    voz
      ..dizer(' bares ')
      ..terminar();
    await pumpEventQueue();
    expect((estado() as DitadoPronto).texto, 'bares');
  });

  test('parar aceita o que foi dito, com o fim que ainda chega', () async {
    await abrir();
    voz.dizer('cinema');
    await pumpEventQueue();
    await ditado().parar();
    await ditado().parar();
    expect(voz.paradas, 1);
    expect((estado() as DitadoOuvindo).parando, isTrue);
    voz
      ..dizer('cinema aberto')
      ..terminar();
    await pumpEventQueue();
    expect((estado() as DitadoPronto).texto, 'cinema aberto');
  });

  test('negada, não pede de novo a cada toque; liberada, volta', () async {
    voz
      ..permitida = false
      ..aceita = false;
    var folha = await abrir();
    await ditado().continuar();
    expect(motivo(), MotivoSemVoz.semPermissao);
    folha.close();
    await pumpEventQueue();

    folha = await abrir();
    expect(motivo(), MotivoSemVoz.semPermissao);
    await ditado().comecar();
    expect(voz.pedidos, 1);
    await ditado().abrirAjustes();
    expect(voz.ajustes, 1);

    voz.permitida = true;
    await ditado().comecar();
    expect(estado(), isA<DitadoOuvindo>());
    // Tirada depois nos ajustes, a explicação volta
    folha.close();
    await pumpEventQueue();
    voz.permitida = false;
    await abrir();
    expect(estado(), isA<DitadoExplicando>());
  });

  test('sair do app para de gravar e descarta', () async {
    await abrir();
    voz.dizer('bar');
    await pumpEventQueue();
    container.read(appVisivelProvider.notifier).sumiu();
    await pumpEventQueue();
    expect(estado(), isA<DitadoInterrompido>());
    expect(voz.gravando, isFalse);
    expect(voz.canceladas, 1);
  });

  test('fechar a folha para de gravar', () async {
    final folha = await abrir();
    expect(voz.gravando, isTrue);
    folha.close();
    await pumpEventQueue();
    expect(voz.gravando, isFalse);
  });

  test('fechar ou sair durante o preparo não liga o microfone', () async {
    for (final sair in [
      (ProviderSubscription<EstadoDitado> f) => f.close(),
      (ProviderSubscription<EstadoDitado> f) =>
          container.read(appVisivelProvider.notifier).sumiu(),
    ]) {
      container.read(appVisivelProvider.notifier).apareceu();
      voz.espera = Completer();
      final folha = await abrir();
      sair(folha);
      await pumpEventQueue();
      voz.espera!.complete();
      await pumpEventQueue();
      expect(voz.ouviu, isEmpty);
      folha.close();
      await pumpEventQueue();
    }
  });

  test('cada problema vira uma mensagem, e dá para tentar de novo', () async {
    voz.problema = MotivoSemVoz.indisponivel;
    await abrir();
    expect(motivo(), MotivoSemVoz.indisponivel);
    voz.problema = null;
    for (final m in [
      MotivoSemVoz.semRede,
      MotivoSemVoz.erro,
      MotivoSemVoz.nadaOuvido,
    ]) {
      await ditado().comecar();
      voz.falhar(m);
      await pumpEventQueue();
      expect(motivo(), m);
    }
    await ditado().comecar();
    voz.terminar();
    await pumpEventQueue();
    expect(motivo(), MotivoSemVoz.nadaOuvido);
    expect(
      {for (final m in MotivoSemVoz.values) FalhaVoz(m).mensagem}.length,
      5,
    );
  });

  test('o que já foi dito vale se o sistema só não ouviu o resto', () async {
    await abrir();
    voz
      ..dizer('bares')
      ..falhar(MotivoSemVoz.nadaOuvido);
    await pumpEventQueue();
    expect((estado() as DitadoPronto).texto, 'bares');

    // Sem rede, o texto pode estar pela metade
    await ditado().comecar();
    voz
      ..dizer('bar')
      ..falhar(MotivoSemVoz.semRede);
    await pumpEventQueue();
    expect(motivo(), MotivoSemVoz.semRede);
  });
}
