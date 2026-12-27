import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';

PontoInteresse _lugar(String id, {String? endereco}) => PontoInteresse(
  id: id,
  nome: id,
  categoria: Categoria.bar,
  local: ondeEstou,
  endereco: endereco,
);

const _rio = Cidade('Rio de Janeiro', 'RJ', Coordenada(-22.9511, -43.1809));

const _semRede = FalhaLugares('Sem conexão com a internet.');

void main() {
  late LugaresFalsos lugares;
  late LocalizacaoFalsa local;
  late ProviderContainer container;
  late List<EstadoLugares> estados;

  EstadoLugares estado() => container.read(lugaresNoMapaProvider);
  LugaresProntos prontos() => estado() as LugaresProntos;

  /// Abre o app com "a" e "b" no mapa e o tempo sob controle.
  void comTempoFalso(void Function(FakeAsync async) corpo) {
    fakeAsync((async) {
      lugares = LugaresFalsos([_lugar('a'), _lugar('b')]);
      local = LocalizacaoFalsa();
      estados = [];
      container = ProviderContainer(
        overrides: [
          servicoLocalizacaoProvider.overrideWithValue(local),
          repositorioLugaresProvider.overrideWithValue(lugares),
          aleatorioProvider.overrideWithValue(const AcasoFixo(1)),
          relogioProvider.overrideWithValue(
            RelogioDoTeste(noiteDeDomingo, () => async.elapsed),
          ),
        ],
      )..listen(lugaresNoMapaProvider, (_, e) => estados.add(e));
      async.flushMicrotasks();
      expect(prontos().dados.lugares, hasLength(2));
      corpo(async);
      container.dispose();
      async.flushMicrotasks();
      expect(lugares.conexoes, isEmpty);
      expect(async.pendingTimers, isEmpty);
    });
  }

  test('aplica as mudanças sem voltar a carregar', () {
    comTempoFalso((async) {
      final hora = noiteDeDomingo.add(const Duration(minutes: 1));
      lugares.emitir(
        LugaresMudaram(
          alterados: [
            _lugar('b', endereco: 'Rua X'),
            _lugar('c'),
          ],
          removidos: const {'a'},
          atualizadoEm: hora,
        ),
      );
      async.flushMicrotasks();
      expect(prontos().dados.lugares, [
        _lugar('b', endereco: 'Rua X'),
        _lugar('c'),
      ]);
      expect(prontos().dados.atualizadoEm, hora);
      expect(estados, everyElement(isA<LugaresProntos>()));
      expect(lugares.pedidos, isEmpty);
    });
  });

  test('sem mudanças, a hora da atualização anda', () {
    comTempoFalso((async) {
      async.elapse(const Duration(minutes: 2));
      lugares.emitir(const NadaMudou());
      async.flushMicrotasks();
      expect(
        prontos().dados.atualizadoEm,
        noiteDeDomingo.add(const Duration(minutes: 2)),
      );
      expect(prontos().dados.lugares, hasLength(2));
    });
  });

  test('queda: mantém os dados, avisa e reconecta em 1, 2, 4 s', () {
    comTempoFalso((async) {
      final boa = lugares.resposta;
      lugares
        ..resposta = const Erro(_semRede)
        ..derrubar(_semRede);
      async.flushMicrotasks();
      expect(prontos().aviso, _semRede);
      expect(prontos().dados.lugares, hasLength(2));
      expect(prontos().dados.atualizadoEm, noiteDeDomingo);

      final quando = <int>[];
      for (var s = 1; s <= 7; s++) {
        final antes = lugares.conectadosEm.length;
        async.elapse(const Duration(seconds: 1));
        if (lugares.conectadosEm.length > antes) quando.add(s);
      }
      expect(quando, [1, 3, 7]);

      lugares.resposta = boa;
      async.elapse(const Duration(seconds: 8));
      expect(prontos().aviso, isNull);
    });
  });

  test('sem conexão ao vivo, cai para a consulta a cada 30 s', () {
    comTempoFalso((async) {
      final boa = lugares.resposta;
      lugares
        ..resposta = const Erro(_semRede)
        ..derrubar(_semRede);
      async.elapse(const Duration(seconds: 3));
      // A terceira falha seguida liga a consulta
      expect(lugares.pedidos, hasLength(1));
      async.elapse(const Duration(seconds: 60));
      expect(lugares.pedidos, hasLength(3));
      expect(prontos().aviso, _semRede);

      // Só a consulta volta: os dados ficam em dia, sem aviso piscando
      lugares.aoVivo = const Erro(_semRede);
      lugares.resposta = boa;
      async.elapse(const Duration(seconds: 30));
      estados.clear();
      async.elapse(const Duration(minutes: 3));
      expect(estados, isNotEmpty);
      expect(
        estados,
        everyElement(
          isA<LugaresProntos>().having((e) => e.aviso, 'aviso', isNull),
        ),
      );

      // A conexão volta: a consulta para
      lugares.aoVivo = null;
      async.elapse(const Duration(seconds: 61));
      lugares.emitir(const NadaMudou());
      async.flushMicrotasks();
      final pedidos = lugares.pedidos.length;
      async.elapse(const Duration(minutes: 5));
      expect(lugares.pedidos, hasLength(pedidos));
    });
  });

  test('consulta que responde tarde não apaga o que a conexão trouxe', () {
    comTempoFalso((async) {
      lugares
        ..aoVivo = const Erro(_semRede)
        ..derrubar(_semRede);
      async.elapse(const Duration(seconds: 32));
      expect(lugares.pedidos, hasLength(1));
      // A segunda consulta sai e fica esperando a resposta
      final espera = lugares.espera = Completer<void>();
      async.elapse(const Duration(seconds: 2));
      expect(lugares.pedidos, hasLength(2));

      lugares
        ..espera = null
        ..aoVivo = Ok(
          LugaresProximos(
            lugares: [_lugar('do Rio')],
            atualizadoEm: noiteDeDomingo,
            demonstracao: false,
          ),
        );
      container.read(localAtualProvider.notifier).escolherCidade(_rio);
      async.elapse(const Duration(seconds: 61));
      espera.complete();
      async.flushMicrotasks();
      expect(prontos().dados.lugares, [_lugar('do Rio')]);
    });
  });

  test('aparelho fora de hora: a atualização segue a hora do servidor', () {
    comTempoFalso((async) {
      final servidor = noiteDeDomingo.add(const Duration(hours: 1));
      lugares.emitir(
        LugaresMudaram(
          alterados: [_lugar('c')],
          removidos: const {},
          atualizadoEm: servidor,
        ),
      );
      async.elapse(const Duration(minutes: 1));
      lugares.emitir(const NadaMudou());
      async.flushMicrotasks();
      expect(
        prontos().dados.atualizadoEm,
        servidor.add(const Duration(minutes: 1)),
      );
    });
  });

  test('conexão que cai logo após a lista não zera a espera', () {
    comTempoFalso((async) {
      final antes = lugares.conectadosEm.length;
      for (var i = 0; i < 60; i++) {
        if (lugares.conexoes.isNotEmpty) lugares.derrubar();
        async.elapse(const Duration(seconds: 1));
      }
      expect(lugares.conectadosEm.length - antes, lessThanOrEqualTo(6));
    });
  });

  test('o servidor encerrar a conexão não é motivo de aviso', () {
    comTempoFalso((async) {
      lugares.derrubar();
      async.elapse(const Duration(seconds: 2));
      expect(estados.whereType<LugaresProntos>().map((e) => e.aviso), [
        for (final _ in estados) null,
      ]);
      expect(lugares.conexoes, hasLength(1));
    });
  });

  test('escondido, fecha a conexão; ao voltar, conecta de novo', () {
    comTempoFalso((async) {
      final visivel = container.read(appVisivelProvider.notifier)..sumiu();
      async.flushMicrotasks();
      expect(lugares.conexoes, isEmpty);
      expect(local.passos.hasListener, isFalse);
      async.elapse(const Duration(minutes: 10));
      expect(lugares.conectadosEm, hasLength(1));
      expect(prontos().dados.lugares, hasLength(2));

      visivel.apareceu();
      async.flushMicrotasks();
      expect(lugares.conexoes, hasLength(1));
      expect(local.passos.hasListener, isTrue);
      expect(estados, everyElement(isA<LugaresProntos>()));
    });
  });

  test('quem anda pouco não busca de novo; longe, sim, sem apagar a tela', () {
    comTempoFalso((async) {
      Coordenada norte(double metros) =>
          Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng);
      local.passos.add(Ok(norte(100)));
      async.flushMicrotasks();
      expect(
        (container.read(localAtualProvider) as LocalPronto).centro,
        norte(100),
      );
      expect(lugares.conectadosEm, hasLength(1));

      local.passos.add(Ok(norte(400)));
      async.flushMicrotasks();
      expect(lugares.conectadosEm, [ondeEstou, norte(400)]);
      expect(estados, everyElement(isA<LugaresProntos>()));

      local.passos.add(Ok(norte(9000)));
      async.flushMicrotasks();
      expect(estados.whereType<LugaresCarregando>(), hasLength(1));
      expect(estado(), isA<LugaresProntos>());
    });
  });

  test('GPS desligado: guarda a última posição e volta a seguir sozinho', () {
    comTempoFalso((async) {
      LocalPronto pronto() => container.read(localAtualProvider) as LocalPronto;
      const desligado = FalhaLocalizacao(
        MotivoSemLocalizacao.gpsDesligado,
        'desligada',
      );
      local.falhaAoSeguir = desligado;
      final visivel = container.read(appVisivelProvider.notifier)
        ..sumiu()
        ..apareceu();
      async.flushMicrotasks();
      expect(pronto().centro, ondeEstou);
      expect(pronto().falha, desligado);

      async.elapse(const Duration(seconds: 20));
      expect(pronto().falha, desligado);
      local.falhaAoSeguir = null;
      async.elapse(const Duration(seconds: 15));
      const novo = Coordenada(-23.5615, -46.6559);
      local.passos.add(const Ok(novo));
      async.flushMicrotasks();
      expect(pronto().centro, novo);
      expect(pronto().falha, isNull);

      // Escondido ou em outra cidade, não fica tentando
      local.falhaAoSeguir = desligado;
      visivel
        ..sumiu()
        ..apareceu();
      async.flushMicrotasks();
      container.read(localAtualProvider.notifier).escolherCidade(_rio);
      async.elapse(const Duration(seconds: 30));
      expect(pronto().falha, isNull);
      expect(pronto().cidade, _rio);
    });
  });
}
