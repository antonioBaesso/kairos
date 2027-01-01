import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/perfil.dart';
import '../domain/plano.dart';
import '../domain/regras_locais.dart';
import '../domain/roteiro.dart';
import '../domain/tema.dart';
import 'memoria.dart';

final assistenteProvider = Provider<Assistente>(
  (ref) => throw StateError('assistenteProvider precisa ser injetado'),
);

final planejadorProvider = Provider<Planejador>(
  (ref) => throw StateError('planejadorProvider precisa ser injetado'),
);

/// A pessoa quer ver lugares adultos. Ligado em `app/`.
final adultosLigadosProvider = Provider((ref) => false);

/// A hora da última resposta, para dizer "hoje" ou "amanhã".
final agoraDaConversaProvider = Provider((ref) {
  ref.watch(conversaProvider);
  return ref.watch(relogioProvider).agora();
});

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
  const FalaDoAssistente(this.resposta, {this.lembrados = const []});

  final Resposta resposta;

  /// Gostos que a pessoa acabou de contar e que o app guardou.
  final List<String> lembrados;
}

final class FalaDoRoteiro extends Fala {
  const FalaDoRoteiro(
    this.paradas, {
    this.pedido = const PreferenciasRoteiro(),
  });

  final PreferenciasRoteiro pedido;

  /// Vazia quando nada coube no pedido.
  final List<Parada> paradas;
}

/// Feita pela inteligência artificial, com a memória da pessoa.
final class FalaDoPlano extends Fala {
  const FalaDoPlano(this.plano);

  final Plano plano;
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
    final resposta = await _respostaPara(
      mensagem,
      falas.sublist(0, falas.length - 1),
    );
    if (!ref.mounted) return;
    // Quem pergunta por cinema mostra interesse; quem conta um gosto já o tem
    // guardado
    if (resposta is! FalaComFalha && !dizGosto(mensagem)) {
      await ref
          .read(memoriaProvider.notifier)
          .escolheu(Tema.citadosEm(semRecusas(mensagem)), _pontosDaPergunta);
    }
    if (!ref.mounted || vez != _vez) return;
    state = EstadoConversa(falas: [...falas, resposta]);
  }

  static const _pontosDaPergunta = 2;

  Future<Fala> _respostaPara(String mensagem, List<Fala> antes) async {
    final mapa = ref.read(noMapaProvider);
    final centro = mapa.centro;
    if (centro == null) {
      return FalaComFalha(
        FalhaAssistente(
          tr(
            "I don't know where you are yet.",
            'Ainda não sei onde você está.',
          ),
        ),
      );
    }
    final memoria = ref.read(memoriaProvider.notifier);
    Contexto comMemoria(Memoria m) => Contexto(
      centro: centro,
      agora: ref.read(relogioProvider).agora(),
      lugares: mapa.lugares,
      perfil: Perfil.de(m),
    );
    var contexto = comMemoria(await memoria.pronta());
    switch (await _planejar(mensagem, contexto, antes)) {
      case Erro(:final falha):
        return FalaComFalha(falha);
      case Ok(:final valor?):
        return FalaDoPlano(valor);
      case Ok(valor: null):
        break;
    }
    // Sem inteligência artificial, os gostos e o roteiro saem das regras do app
    final ditos = gostosDitos(mensagem);
    final lembrados = ditos.isNotEmpty && await memoria.aprender(ditos) is Ok
        ? ditos
        : const <String>[];
    contexto = comMemoria(await memoria.pronta());
    // Os lugares do mapa não dizem se são saunas ou LGBT: melhor avisar
    if (pedeForaDoMapa(mensagem)) {
      return FalaDoAssistente(RegrasLocais.sugerir(mensagem, contexto));
    }
    if (PreferenciasRoteiro.ler(mensagem) case final pedido?) {
      return FalaDoRoteiro(montarRoteiro(pedido, contexto), pedido: pedido);
    }
    return switch (await ref
        .read(assistenteProvider)
        .responder(mensagem, contexto)) {
      Ok(:final valor) => FalaDoAssistente(valor, lembrados: lembrados),
      Erro(:final falha) => FalaComFalha(falha),
    };
  }

  static const _falasEnviadas = 8;

  Future<Result<Plano?>> _planejar(
    String mensagem,
    Contexto contexto,
    List<Fala> antes,
  ) async {
    final memoria = ref.read(memoriaProvider.notifier);
    final escritas = [for (final f in antes) ?_escrita(f)];
    final resposta = await ref
        .read(planejadorProvider)
        .planejar(
          PedidoDePlano(
            mensagem: mensagem,
            contexto: contexto,
            memoria: await memoria.pronta(),
            conversa: escritas.length <= _falasEnviadas
                ? escritas
                : escritas.sublist(escritas.length - _falasEnviadas),
            temRoteiro: antes.any(
              (f) => f is FalaDoPlano && f.plano.paradas.isNotEmpty,
            ),
            adultos: ref.read(adultosLigadosProvider),
          ),
        );
    if (resposta case Ok(valor: final plano?)) {
      final gostos = [
        for (final a in plano.aprendidos)
          if (!a.sensivel) a.texto,
      ];
      if (gostos.isNotEmpty) await memoria.aprender(gostos);
      if (plano.transporte case final t?) await memoria.preferir(t);
      return Ok(plano.comLugaresDe(contexto.lugares));
    }
    return resposta;
  }
}

/// O roteiro por escrito, para a pessoa poder pedir mudanças nele.
FalaAnterior? _escrita(Fala fala) {
  final (daPessoa, texto) = switch (fala) {
    FalaDaPessoa(:final texto) => (true, texto),
    FalaDoPlano(:final plano) => (
      false,
      [
        plano.texto,
        for (final p in plano.paradas)
          '${horaEscrita(p.chegada, p.lugar.fusoMinutos)} ${p.lugar.nome}',
      ].join('\n'),
    ),
    FalaDoAssistente(:final resposta) => (false, resposta.texto),
    FalaDoRoteiro() || FalaComFalha() => (false, ''),
  };
  if (texto.isEmpty) return null;
  const maximo = 600;
  return (
    daPessoa: daPessoa,
    texto: texto.length <= maximo ? texto : texto.substring(0, maximo),
  );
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
