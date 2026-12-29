import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

final _mapa = NotifierProvider<_Mapa, NoMapa>(_Mapa.new);

final class _Mapa extends Notifier<NoMapa> {
  @override
  NoMapa build() => (
    centro: ondeEstou,
    cidade: null,
    lugares: [enseada],
    demonstracao: false,
  );

  void mudar(NoMapa novo) => state = novo;
}

void main() {
  late AssistenteFalso assistente;
  late ProviderContainer container;
  Conversa conversa() => container.read(conversaProvider.notifier);
  EstadoConversa estado() => container.read(conversaProvider);

  setUp(() {
    assistente = AssistenteFalso();
    container = ProviderContainer(
      overrides: [
        assistenteProvider.overrideWithValue(assistente),
        planejadorProvider.overrideWithValue(const SemPlanejador()),
        repositorioMemoriaProvider.overrideWithValue(MemoriaFalsa()),
        noMapaProvider.overrideWith((ref) => ref.watch(_mapa)),
        relogioProvider.overrideWithValue(RelogioParado(noiteDeDomingo)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(conversaProvider, (_, _) {});
  });

  test('manda local, hora e lugares; mostra pensando até responder', () async {
    final espera = assistente.espera = Completer<void>();
    final pergunta = conversa().perguntar('  oi  ');
    expect(estado().pensando, isTrue);
    expect((estado().falas.single as FalaDaPessoa).texto, 'oi');
    // Enquanto pensa, não manda outra
    await conversa().perguntar('de novo');
    espera.complete();
    await pergunta;
    expect(estado().pensando, isFalse);
    expect(estado().falas.last, isA<FalaDoAssistente>());
    expect(assistente.perguntas, ['oi']);
    expect(assistente.contexto!.centro, ondeEstou);
    expect(assistente.contexto!.agora, noiteDeDomingo);
    expect(assistente.contexto!.lugares, [enseada]);
  });

  test('sem o planejador, sauna e LGBT recebem um aviso', () async {
    for (final pedido in ['tem sauna?', 'roteiro com clube gay']) {
      await conversa().perguntar(pedido);
      final fala = estado().falas.last as FalaDoAssistente;
      expect(fala.resposta.basica, isTrue);
      expect(fala.resposta.sugestoes, isEmpty);
    }
    expect(assistente.perguntas, isEmpty);
  });

  test('texto vazio não vira pergunta', () async {
    await conversa().perguntar('   ');
    expect(estado().falas, isEmpty);
    expect(assistente.perguntas, isEmpty);
  });

  test('depois de falhar, tentar de novo não repete a pergunta', () async {
    assistente.resposta = const Erro(FalhaAssistente('caiu'));
    await conversa().perguntar('oi');
    expect((estado().falas.last as FalaComFalha).falha.mensagem, 'caiu');
    assistente.resposta = const Ok(Resposta(texto: 'Certo.', basica: false));
    await conversa().tentarDeNovo();
    expect(estado().falas, hasLength(2));
    expect(estado().falas.last, isA<FalaDoAssistente>());
    expect(assistente.perguntas, ['oi', 'oi']);
    // Sem falha, não há o que tentar
    await conversa().tentarDeNovo();
    expect(assistente.perguntas, hasLength(2));
  });

  test('em outra cidade a conversa recomeça, sem a resposta antiga', () async {
    final espera = assistente.espera = Completer<void>();
    final antiga = conversa().perguntar('oi');
    container.read(_mapa.notifier).mudar((
      centro: rio.centro,
      cidade: 'Rio de Janeiro',
      lugares: const [],
      demonstracao: false,
    ));
    expect(estado().falas, isEmpty);
    espera.complete();
    await antiga;
    expect(estado().falas, isEmpty);
    expect(estado().pensando, isFalse);
  });

  test('andar ou receber lugares novos não apaga a conversa', () async {
    await conversa().perguntar('oi');
    container.read(_mapa.notifier).mudar((
      centro: enseada.local,
      cidade: null,
      lugares: const [],
      demonstracao: false,
    ));
    expect(estado().falas, hasLength(2));
  });

  test('sem localização, explica em vez de perguntar', () async {
    container.read(_mapa.notifier).mudar((
      centro: null,
      cidade: null,
      lugares: const [],
      demonstracao: false,
    ));
    await conversa().perguntar('oi');
    expect(estado().falas.last, isA<FalaComFalha>());
    expect(assistente.perguntas, isEmpty);
  });
}
