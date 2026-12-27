import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/roteiro.dart';

final assistenteProvider = Provider<Assistente>(
  (ref) => throw StateError('assistenteProvider precisa ser injetado'),
);

/// O que está no mapa agora. Ligado em `app/`.
final noMapaProvider = Provider<NoMapa>(
  (ref) => throw StateError('noMapaProvider precisa ser injetado'),
);

typedef NoMapa = ({
  /// Nulo sem localização.
  Coordenada? centro,

  /// A cidade que a pessoa escolheu explorar. Nulo onde ela está.
  String? cidade,
  List<PontoInteresse> lugares,
  bool demonstracao,
});

final conversaProvider = NotifierProvider<Conversa, EstadoConversa>(
  Conversa.new,
);

final class EstadoConversa {
  const EstadoConversa({this.falas = const [], this.pensando = false});

  final List<Fala> falas;
  final bool pensando;
}

sealed class Fala {
  const Fala();
}

final class FalaDaPessoa extends Fala {
  const FalaDaPessoa(this.texto);

  final String texto;
}

final class FalaDoAssistente extends Fala {
  const FalaDoAssistente(this.resposta);

  final Resposta resposta;
}

final class FalaDoRoteiro extends Fala {
  const FalaDoRoteiro(this.paradas);

  /// Vazia quando nada coube no pedido.
  final List<Parada> paradas;
}

/// Fica no lugar da resposta que não veio.
final class FalaComFalha extends Fala {
  const FalaComFalha(this.falha);

  final Falha falha;
}

/// A conversa dura enquanto o app está aberto e recomeça em outra cidade.
final class Conversa extends Notifier<EstadoConversa> {
  static const tamanhoDaMensagem = 500;

  /// Muda a cada recomeço, para uma resposta antiga não entrar na nova.
  int _vez = 0;

  @override
  EstadoConversa build() {
    ref.watch(noMapaProvider.select((m) => m.cidade));
    _vez++;
    return const EstadoConversa();
  }

  Future<void> perguntar(String texto) async {
    final mensagem = texto.trim();
    if (mensagem.isEmpty || state.pensando) return;
    await _responder([...state.falas, FalaDaPessoa(mensagem)], mensagem);
  }

  /// Refaz a pergunta que falhou, sem repeti-la na tela.
  Future<void> tentarDeNovo() async {
    if (state.pensando) return;
    if (state.falas case [
      ...final antes,
      FalaDaPessoa(:final texto) && final pergunta,
      FalaComFalha(),
    ]) {
      await _responder([...antes, pergunta], texto);
    }
  }

  Future<void> _responder(List<Fala> falas, String mensagem) async {
    final vez = _vez;
    state = EstadoConversa(falas: falas, pensando: true);
    final resposta = await _respostaPara(mensagem);
    if (!ref.mounted || vez != _vez) return;
    state = EstadoConversa(falas: [...falas, resposta]);
  }

  Future<Fala> _respostaPara(String mensagem) async {
    final mapa = ref.read(noMapaProvider);
    final centro = mapa.centro;
    if (centro == null) {
      return const FalaComFalha(
        FalhaAssistente('Ainda não sei onde você está.'),
      );
    }
    final contexto = Contexto(
      centro: centro,
      agora: ref.read(relogioProvider).agora(),
      lugares: mapa.lugares,
    );
    // O roteiro sai do aparelho: não gasta inteligência artificial
    if (PreferenciasRoteiro.ler(mensagem) case final pedido?) {
      return FalaDoRoteiro(montarRoteiro(pedido, contexto));
    }
    return switch (await ref
        .read(assistenteProvider)
        .responder(mensagem, contexto)) {
      Ok(:final valor) => FalaDoAssistente(valor),
      Erro(:final falha) => FalaComFalha(falha),
    };
  }
}

/// As últimas escolhas, para ajustar um roteiro sem começar do zero.
final preferenciasRoteiroProvider =
    NotifierProvider<EscolhasDoRoteiro, PreferenciasRoteiro>(
      EscolhasDoRoteiro.new,
    );

final class EscolhasDoRoteiro extends Notifier<PreferenciasRoteiro> {
  @override
  PreferenciasRoteiro build() => const PreferenciasRoteiro();

  void mudar(PreferenciasRoteiro novas) => state = novas;
}
