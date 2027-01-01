import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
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
import 'ligacoes.dart';
import 'memoria.dart';
import 'surpreender.dart';

export 'fala.dart';
export 'ligacoes.dart';

/// A hora da última resposta, para dizer "hoje" ou "amanhã".
final agoraDaConversaProvider = Provider((ref) {
  ref.watch(conversaProvider);
  return ref.watch(relogioProvider).agora();
});

FalhaAssistente get semLocal => FalhaAssistente(
  tr("I don't know where you are yet.", 'Ainda não sei onde você está.'),
);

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

  /// O que esta conversa pôs na memória, para limpar junto com ela.
  final _gostos = <String>{};
  final _pontos = <Tema, int>{};

  @override
  EstadoConversa build() {
    ref.watch(noMapaProvider.select((m) => m.cidade));
    _vez++;
    _gostos.clear();
    _pontos.clear();
    return const EstadoConversa();
  }

  /// Recomeça do zero: esquece as mensagens, as recusas, as escolhas do roteiro
  /// e o que foi aprendido nesta conversa. O que já estava na memória fica, e o
  /// transporte também.
  Future<Result<void>> limpar() async {
    if (state.pensando) return const Ok(null);
    final falas = state.falas;
    state = EstadoConversa(falas: falas, pensando: true);
    final vez = _vez;
    final esqueceu = await ref
        .read(memoriaProvider.notifier)
        .desaprender({..._gostos}, {..._pontos});
    if (!ref.mounted || vez != _vez) return esqueceu;
    if (esqueceu is Erro) {
      state = EstadoConversa(falas: falas);
      return esqueceu;
    }
    ref
      ..invalidate(surpreenderProvider)
      ..invalidate(preferenciasRoteiroProvider)
      ..invalidateSelf();
    return esqueceu;
  }

  /// Guarda os gostos e anota os que são novos.
  Future<Result<void>> _aprender(List<String> gostos) async {
    final memoria = ref.read(memoriaProvider.notifier);
    final antes = (await memoria.pronta()).gostos;
    final guardou = await memoria.aprender(gostos);
    if (guardou is Ok) _gostos.addAll(gostos.where((g) => !antes.contains(g)));
    return guardou;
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
    pedido ??= PedidoDeSurpresa(sem: _sem(state.falas));
    pedido = pedido.mudar(pedido.sem, agora);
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
      final temas = Tema.citadosEm(semRecusas(mensagem));
      final guardou = await ref
          .read(memoriaProvider.notifier)
          .escolheu(temas, _pontosDaPergunta);
      if (guardou is Ok && vez == _vez) {
        for (final t in temas) {
          _pontos[t] = (_pontos[t] ?? 0) + _pontosDaPergunta;
        }
      }
    }
    if (!ref.mounted || vez != _vez) return;
    state = EstadoConversa(falas: [...falas, resposta]);
  }

  PedidoDeSurpresa? _surpresaPedida(String mensagem, List<Fala> antes) {
    final agora = ref.read(relogioProvider).agora();
    final sem = _sem([...antes, FalaDaPessoa(mensagem)]);
    if (pedeSurpresa(mensagem)) {
      return PedidoDeSurpresa.ler(mensagem, agora, sem: sem);
    }
    // "Sem restaurante", logo depois de uma surpresa, corrige a surpresa
    return switch (antes) {
      [
        ...,
        FalaDaPessoa(surpresa: final anterior?),
        FalaDaSurpresa() || FalaSemSurpresa(),
      ]
          when soRecusa(mensagem) =>
        anterior.mudar(sem, agora),
      _ => null,
    };
  }

  /// Os tipos que a pessoa recusou na conversa e não voltou a pedir.
  static Set<Tema> _sem(List<Fala> falas) =>
      semNaConversa([for (final f in falas.whereType<FalaDaPessoa>()) f.texto]);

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
    final lembrados = ditos.isNotEmpty && await _aprender(ditos) is Ok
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
    final cidade = ref.read(cidadeDoTransporteProvider);
    final escritas = [for (final f in antes) ?porEscrito(f)];
    final resposta = await ref
        .read(planejadorProvider)
        .planejar(
          PedidoDePlano(
            mensagem: mensagem,
            contexto: contexto,
            memoria: (await memoria.pronta()).naCidade(cidade),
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
      if (gostos.isNotEmpty) await _aprender(gostos);
      if (plano.transporte case final t?) {
        await memoria.preferir(t, cidade: cidade);
      }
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
