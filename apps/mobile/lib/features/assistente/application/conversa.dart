import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/favoritos_no_roteiro.dart';
import '../domain/perfil.dart';
import '../domain/plano.dart';
import '../domain/recusas.dart';
import '../domain/regras_locais.dart';
import '../domain/roteiro.dart';
import '../domain/surpresa.dart';
import '../domain/tema.dart';
import 'fala.dart';
import 'memoria.dart';
import 'surpreender.dart';

export 'fala.dart';

final assistenteProvider = Provider<Assistente>(
  (ref) => throw StateError('assistenteProvider precisa ser injetado'),
);

final planejadorProvider = Provider<Planejador>(
  (ref) => throw StateError('planejadorProvider precisa ser injetado'),
);

/// A pessoa quer ver lugares adultos. Ligado em `app/`.
final adultosLigadosProvider = Provider((ref) => false);

/// Os ids dos favoritos que a pessoa pode ver, do mais perto ao mais longe.
/// Nulo se não der para abri-los. Ligado em `app/`.
final favoritosDaPessoaProvider = Provider<Future<List<String>?> Function()>(
  (ref) =>
      () async => const [],
);

/// A hora da última resposta, para dizer "hoje" ou "amanhã".
final agoraDaConversaProvider = Provider((ref) {
  ref.watch(conversaProvider);
  return ref.watch(relogioProvider).agora();
});

FalhaAssistente get semLocal => FalhaAssistente(
  tr("I don't know where you are yet.", 'Ainda não sei onde você está.'),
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

  /// Sem [pedido], é uma surpresa para agora, sem o que a pessoa já recusou.
  Future<void> surpreender([PedidoDeSurpresa? pedido]) async {
    if (state.pensando) return;
    final agora = ref.read(relogioProvider).agora();
    // O botão pode ficar na tela até o horário dele passar
    pedido =
        (pedido ??
                PedidoDeSurpresa(
                  sem: _ultimoPedido(state.falas)?.sem ?? const {},
                ))
            .semTambem(const {}, agora);
    final texto = pedido.porEscrito(agora);
    await _responder([
      ...state.falas,
      FalaDaPessoa(texto, surpresa: pedido),
    ], texto);
  }

  /// Refaz a pergunta que falhou, sem repeti-la na tela.
  Future<void> tentarDeNovo() async {
    if (state.pensando) return;
    if (state.falas case [
      ...final antes,
      FalaDaPessoa(:final texto) && final pergunta,
      FalaComFalha(:final usarFavoritos),
    ]) {
      await _responder([...antes, pergunta], texto, usar: usarFavoritos);
    }
  }

  /// Monta o roteiro que esperava a resposta. Vale só para ele.
  Future<void> responderFavoritos({required bool usar}) async {
    if (state.pensando) return;
    if (state.falas case [
      ...final antes,
      FalaDaPessoa(:final texto) && final pergunta,
      FalaDosFavoritos(),
    ]) {
      await _responder([...antes, pergunta], texto, usar: usar);
    }
  }

  void cancelarRoteiro() {
    if (state.falas case [...final antes, FalaDosFavoritos()]) {
      state = EstadoConversa(falas: [...antes, const FalaCancelada()]);
    }
  }

  Future<void> _responder(
    List<Fala> falas,
    String mensagem, {
    bool? usar,
  }) async {
    final vez = _vez;
    state = EstadoConversa(falas: falas, pensando: true);
    final antes = falas.sublist(0, falas.length - 1);
    final quer = usar ?? _disseSobreFavoritos(mensagem, antes);
    final surpresa = switch (falas.last) {
      FalaDaPessoa(surpresa: final pedido?) => pedido,
      _ => _surpresaPedida(mensagem, antes),
    };
    if (surpresa != null) {
      falas = [...antes, FalaDaPessoa(mensagem, surpresa: surpresa)];
    }
    var resposta = surpresa == null
        ? await _respostaPara(mensagem, antes, quer)
        : await ref.read(surpreenderProvider)(surpresa, antes);
    if (resposta case FalaComFalha(:final falha)) {
      resposta = FalaComFalha(falha, usarFavoritos: quer);
    }
    if (!ref.mounted) return;
    // Quem pergunta por cinema mostra interesse; quem conta um gosto já o tem
    // guardado
    if (surpresa == null &&
        resposta is! FalaComFalha &&
        // O mesmo pedido volta com a resposta
        resposta is! FalaDosFavoritos &&
        !dizGosto(mensagem)) {
      await ref
          .read(memoriaProvider.notifier)
          .escolheu(Tema.citadosEm(semRecusas(mensagem)), _pontosDaPergunta);
    }
    if (!ref.mounted || vez != _vez) return;
    state = EstadoConversa(falas: [...falas, resposta]);
  }

  PedidoDeSurpresa? _surpresaPedida(String mensagem, List<Fala> antes) {
    final agora = ref.read(relogioProvider).agora();
    final anterior = _ultimoPedido(antes);
    if (pedeSurpresa(mensagem)) {
      return PedidoDeSurpresa.ler(
        mensagem,
        agora,
        antes: anterior?.sem ?? const {},
      );
    }
    // "Sem restaurante", logo depois de uma surpresa, corrige a surpresa
    return switch (antes.lastOrNull) {
      FalaDaSurpresa() || FalaSemSurpresa() when soRecusa(mensagem) =>
        anterior?.semTambem(recusados(mensagem), agora),
      _ => null,
    };
  }

  static PedidoDeSurpresa? _ultimoPedido(List<Fala> falas) => falas.reversed
      .whereType<FalaDaPessoa>()
      .map((f) => f.surpresa)
      .nonNulls
      .firstOrNull;

  static const _pontosDaPergunta = 2;

  /// Vale também o que ela disse antes de o app perguntar outra coisa, como o
  /// transporte.
  static bool? _disseSobreFavoritos(String mensagem, List<Fala> antes) {
    if (querFavoritos(mensagem) case final quer?) return quer;
    for (final f in antes.reversed) {
      switch (f) {
        case FalaDaPessoa(:final texto):
          if (querFavoritos(texto) case final quer?) return quer;
        case FalaDoPlano(:final plano)
            when plano.paradas.isEmpty && plano.opcoes.isNotEmpty:
          continue;
        case _:
          return null;
      }
    }
    return null;
  }

  Future<Fala> _respostaPara(
    String mensagem,
    List<Fala> antes,
    bool? usar,
  ) async {
    final mapa = ref.read(noMapaProvider);
    final centro = mapa.centro;
    if (centro == null) {
      return FalaComFalha(semLocal);
    }
    final favoritos = await ref.read(favoritosDaPessoaProvider)();
    if (favoritos == null && usar != null) {
      return FalaComFalha(
        FalhaAssistente(
          tr(
            "Couldn't open your favorites.",
            'Não foi possível abrir seus favoritos.',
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
    switch (await _planejar(
      mensagem,
      contexto,
      antes,
      favoritos ?? const [],
      usar,
    )) {
      case Erro(:final falha):
        return FalaComFalha(falha);
      case Ok(:final valor?):
        return switch (valor.favoritos) {
          SobreFavoritos.perguntar => FalaDosFavoritos(
            perguntaDosFavoritos,
            cabe: true,
          ),
          SobreFavoritos.nenhum => FalaDosFavoritos(valor.texto, cabe: false),
          _ => FalaDoPlano(valor),
        };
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
      return _montar(pedido, contexto, {...?favoritos}, usar);
    }
    return switch (await ref
        .read(assistenteProvider)
        .responder(mensagem, contexto)) {
      Ok(:final valor) => FalaDoAssistente(valor, lembrados: lembrados),
      Erro(:final falha) => FalaComFalha(falha),
    };
  }

  static Fala _montar(
    PreferenciasRoteiro pedido,
    Contexto contexto,
    Set<String> favoritos,
    bool? usar,
  ) {
    List<Parada> montar(bool? usar) => montarRoteiro(
      pedido,
      contexto,
      favoritos: favoritos,
      usarFavoritos: usar,
    );
    final paradas = montar(usar);
    if (usar == null &&
        [
          ...paradas,
          ...montar(true),
        ].any((p) => favoritos.contains(p.lugar.id))) {
      return FalaDosFavoritos(perguntaDosFavoritos, cabe: true);
    }
    if ((usar ?? false) && paradas.isEmpty) {
      return FalaDosFavoritos(
        nenhumFavorito(
          noHorario: temFavoritoPorPerto(pedido, contexto, favoritos),
        ),
        cabe: false,
      );
    }
    return FalaDoRoteiro(paradas, pedido: pedido, favoritos: usar);
  }

  static const _falasEnviadas = 8;

  Future<Result<Plano?>> _planejar(
    String mensagem,
    Contexto contexto,
    List<Fala> antes,
    List<String> favoritos,
    bool? usar,
  ) async {
    final memoria = ref.read(memoriaProvider.notifier);
    final escritas = [for (final f in antes) ?porEscrito(f)];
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
            favoritos: favoritos,
            usarFavoritos: usar,
            favoritosAntes: antes.reversed
                .whereType<FalaDoPlano>()
                .where((f) => f.plano.paradas.isNotEmpty)
                .firstOrNull
                ?.plano
                .favoritos
                ?.resposta,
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
