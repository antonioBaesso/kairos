import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';

void main() {
  late ProviderContainer container;

  LocalAtual local() => container.read(localAtualProvider.notifier);
  EstadoLocal estado() => container.read(localAtualProvider);
  MotivoSemLocalizacao? motivo() =>
      (estado() as LocalEscolherCidade).falha?.motivo;

  Future<void> iniciar(LocalizacaoFalsa servico) async {
    container = ProviderContainer.test(
      overrides: [servicoLocalizacaoProvider.overrideWithValue(servico)],
    );
    expect(estado(), isA<LocalProcurando>());
    await pumpEventQueue();
  }

  test('com permissão, começa onde a pessoa está', () async {
    final servico = LocalizacaoFalsa();
    await iniciar(servico);

    final pronto = estado() as LocalPronto;
    expect(pronto.centro, ondeEstou);
    expect(pronto.cidade, isNull);
    expect(servico.chamadas, isNot(contains('pedido')));
  });

  test('sem permissão, explica antes de o sistema pedir', () async {
    final servico = LocalizacaoFalsa(atual: PermissaoLocalizacao.naoConcedida);
    await iniciar(servico);
    expect(estado(), isA<LocalExplicarPermissao>());
    expect(servico.chamadas, isEmpty);

    await local().permitir();
    expect(servico.chamadas, ['pedido', 'posição']);
    expect(estado(), isA<LocalPronto>());
  });

  for (final (resposta, esperado) in [
    (PermissaoLocalizacao.naoConcedida, MotivoSemLocalizacao.negada),
    (
      PermissaoLocalizacao.negadaParaSempre,
      MotivoSemLocalizacao.negadaParaSempre,
    ),
  ]) {
    test('resposta ${resposta.name} leva à escolha de cidade', () async {
      await iniciar(
        LocalizacaoFalsa(
          atual: PermissaoLocalizacao.naoConcedida,
          resposta: resposta,
        ),
      );
      await local().permitir();
      expect(motivo(), esperado);
    });
  }

  test('GPS desligado leva à escolha de cidade, sem pedir nada', () async {
    final servico = LocalizacaoFalsa(ligado: false);
    await iniciar(servico);
    expect(motivo(), MotivoSemLocalizacao.gpsDesligado);
    expect(servico.chamadas, isEmpty);
  });

  test('sem sinal leva à escolha de cidade', () async {
    const falha = FalhaLocalizacao(MotivoSemLocalizacao.semSinal, 'Sem sinal');
    await iniciar(LocalizacaoFalsa(posicao: const Erro(falha)));
    expect(motivo(), MotivoSemLocalizacao.semSinal);
  });

  test('voltar dos ajustes com o GPS ligado encontra a pessoa', () async {
    final servico = LocalizacaoFalsa(ligado: false);
    await iniciar(servico);

    await local().conferirAjustes();
    expect(motivo(), MotivoSemLocalizacao.gpsDesligado);

    servico.ligado = true;
    await local().conferirAjustes();
    expect(estado(), isA<LocalPronto>());
  });

  test('ligar o GPS sem ter dado a permissão leva à explicação', () async {
    final servico = LocalizacaoFalsa(
      ligado: false,
      atual: PermissaoLocalizacao.naoConcedida,
    );
    await iniciar(servico);
    servico.ligado = true;
    await local().conferirAjustes();
    expect(estado(), isA<LocalExplicarPermissao>());
    expect(servico.chamadas, isEmpty);
  });

  test('desbloquear a permissão nos ajustes permite pedir de novo', () async {
    final servico = LocalizacaoFalsa(
      atual: PermissaoLocalizacao.negadaParaSempre,
    );
    await iniciar(servico);
    // O Android só diz "bloqueada" depois de um pedido
    servico.atual = PermissaoLocalizacao.naoConcedida;
    await local().conferirAjustes();
    expect(motivo(), MotivoSemLocalizacao.negadaParaSempre);

    await local().abrirAjustes();
    await local().conferirAjustes();
    expect(estado(), isA<LocalExplicarPermissao>());
  });

  test('voltar ao app não insiste com quem acabou de negar', () async {
    final servico = LocalizacaoFalsa(
      atual: PermissaoLocalizacao.naoConcedida,
      resposta: PermissaoLocalizacao.naoConcedida,
    );
    await iniciar(servico);
    await local().permitir();
    await local().conferirAjustes();
    expect(motivo(), MotivoSemLocalizacao.negada);
    expect(servico.chamadas, ['pedido']);
  });

  test('o motivo acompanha o que mudou fora do app', () async {
    final servico = LocalizacaoFalsa(
      atual: PermissaoLocalizacao.negadaParaSempre,
    );
    await iniciar(servico);
    servico.ligado = false;
    await local().conferirAjustes();
    expect(motivo(), MotivoSemLocalizacao.gpsDesligado);
    servico.ligado = true;
    await local().conferirAjustes();
    expect(motivo(), MotivoSemLocalizacao.negadaParaSempre);
  });

  test('voltar ao app não troca a cidade escolhida', () async {
    final servico = LocalizacaoFalsa(ligado: false);
    await iniciar(servico);
    final rio = const CidadesEmbutidas().buscar('rio de janeiro').single;
    local().escolherCidade(rio);

    servico.ligado = true;
    await local().conferirAjustes();
    expect((estado() as LocalPronto).cidade, rio);
  });

  test('posição que chega tarde não substitui a cidade escolhida', () async {
    final servico = LocalizacaoFalsa()..espera = Completer<void>();
    await iniciar(servico);
    final rio = const CidadesEmbutidas().buscar('rio de janeiro').single;
    local().escolherCidade(rio);

    servico.espera!.complete();
    await pumpEventQueue();
    expect((estado() as LocalPronto).cidade, rio);
  });

  test('a posição muda quando a pessoa pede para voltar', () async {
    final servico = LocalizacaoFalsa();
    await iniciar(servico);
    const outro = Coordenada(-22.9, -43.2);
    servico.posicao = const Ok(outro);
    await local().irParaOndeEstou();
    expect((estado() as LocalPronto).centro, outro);
  });
}
