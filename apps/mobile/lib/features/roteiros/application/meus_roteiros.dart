import 'package:collection/collection.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/calcular.dart';
import '../domain/roteiro_agendado.dart';

final repositorioRoteirosProvider = Provider<RepositorioRoteiros>(
  (ref) => throw StateError('repositorioRoteirosProvider precisa ser injetado'),
);

/// O que os roteiros precisam saber do resto do app.
typedef ContextoRoteiros = ({
  FiltroLugares filtro,
  bool demonstracao,

  /// A que a pessoa explora no mapa. Nula onde ela está.
  Cidade? cidade,
  List<PontoInteresse> noMapa,

  /// Nulo para o que a pessoa disse que não quer.
  double? Function(PontoInteresse) gosto,
});

/// Ligado em `app/`.
final contextoRoteirosProvider = Provider<ContextoRoteiros>(
  (ref) => throw StateError('contextoRoteirosProvider precisa ser injetado'),
);

/// Os ids dos favoritos que a pessoa pode ver, depois de lidos do aparelho.
/// Nulo se não der para abri-los. Ligado em `app/`.
final favoritosNosRoteirosProvider = Provider<Future<Set<String>?> Function()>(
  (ref) =>
      () async => const {},
);

/// Diz se um lugar ainda é novidade para a pessoa, para trocar uma parada de
/// uma surpresa. Nulo se não der para saber. Ligado em `app/`.
final novidadeNosRoteirosProvider =
    Provider<Future<bool Function(PontoInteresse)?> Function()>(
      (ref) =>
          () async =>
              (_) => true,
    );

/// Chamado com as paradas de uma surpresa que a pessoa agendou, para o app
/// aprender com isso. Ligado em `app/`.
final aoAgendarSurpresaProvider =
    Provider<void Function(Iterable<PontoInteresse>)>((ref) => (_) {});

/// Os lugares em volta de um ponto, com o horário de agora. Ligado em `app/`.
final lugaresPertoProvider =
    Provider<Future<Result<LugaresProximos>> Function(Coordenada)>(
      (ref) => throw StateError('lugaresPertoProvider precisa ser injetado'),
    );

final meusRoteirosProvider = NotifierProvider<MeusRoteiros, EstadoRoteiros>(
  MeusRoteiros.new,
);

/// Os que a tela pode listar, do que começa antes ao que começa depois. Nulo
/// enquanto não dá para saber. Os de demonstração não se misturam aos reais.
final roteirosVisiveisProvider = Provider<List<RoteiroAgendado>?>((ref) {
  final estado = ref.watch(meusRoteirosProvider);
  if (estado is! RoteirosProntos) return null;
  final demonstracao = ref.watch(
    contextoRoteirosProvider.select((c) => c.demonstracao),
  );
  return estado.todos
      .where((r) => r.ficticio == demonstracao)
      .sortedBy((r) => r.inicio);
});

sealed class EstadoRoteiros {
  const EstadoRoteiros();
}

final class RoteirosCarregando extends EstadoRoteiros {
  const RoteirosCarregando();
}

final class RoteirosIndisponiveis extends EstadoRoteiros {
  const RoteirosIndisponiveis(this.falha);

  final Falha falha;
}

final class RoteirosProntos extends EstadoRoteiros {
  const RoteirosProntos(this.todos);

  final List<RoteiroAgendado> todos;

  RoteiroAgendado? comId(String id) =>
      todos.firstWhereOrNull((r) => r.id == id);
}

typedef DiaEHora = ({Dia dia, int hora, int minuto});

/// Só muda a tela depois de gravar: o que aparece está mesmo guardado.
final class MeusRoteiros extends Notifier<EstadoRoteiros> {
  /// Uma mudança por vez, depois da leitura, para uma não apagar a outra.
  Future<void> _fila = Future.value();

  @override
  EstadoRoteiros build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _fila = Future.microtask(_ler);
    return const RoteirosCarregando();
  }

  Future<void> tentarDeNovo() {
    state = const RoteirosCarregando();
    return _fila = _fila.then((_) => _ler());
  }

  /// Calcula [sugerido] para [quando] e guarda. Devolve o que ficou marcado.
  /// Se [desistiu] antes de gravar, nada muda. [semFavorito] aceita um dia em
  /// que nenhum dos favoritos dele estará aberto.
  Future<Result<RoteiroAgendado>> agendar(
    RoteiroSugerido sugerido,
    DiaEHora quando, {
    bool Function()? desistiu,
    bool semFavorito = false,
  }) {
    final contexto = ref.read(contextoRoteirosProvider);
    final agora = ref.read(relogioProvider).agora();
    return _enfileirar(() async {
      final marcou = await _marcar(
        id: _idNovo(agora),
        sugerido: sugerido,
        quando: quando,
        desistiu: desistiu,
        semFavorito: semFavorito,
        partida: contexto.cidade,
        ficticio: contexto.demonstracao,
        // São os mesmos de que a conversa tirou o roteiro
        lugares: contexto.noMapa,
      );
      if (marcou case Ok(:final valor) when sugerido.surpresa && ref.mounted) {
        ref.read(aoAgendarSurpresaProvider)(valor.paradas.map((p) => p.lugar));
      }
      return marcou;
    });
  }

  /// Calcula de novo, com os horários de agora. Se não der, nada muda.
  Future<Result<RoteiroAgendado>> reagendar(
    String id,
    DiaEHora quando, {
    bool Function()? desistiu,
    bool semFavorito = false,
  }) => _enfileirar(() async {
    final r = switch (state) {
      final RoteirosProntos s => s.comId(id),
      _ => null,
    };
    if (r == null) return Erro(_indisponivel);
    final centro = r.partida?.centro ?? r.pedidas.first.lugar.local;
    switch (await ref.read(lugaresPertoProvider)(centro)) {
      case Erro(:final falha):
        // Com horário velho, poderia marcar um lugar fechado
        return Erro(
          FalhaRoteiro(
            tr(
              '${falha.mensagem} The itinerary stays as it was.',
              '${falha.mensagem} O roteiro continua como estava.',
            ),
          ),
        );
      case Ok(:final valor) when valor.demonstracao != r.ficticio:
        return Erro(
          FalhaRoteiro(
            tr(
              "Opening hours aren't available right now. The itinerary stays as it was.",
              'Os horários não estão disponíveis agora. O roteiro continua '
                  'como estava.',
            ),
          ),
        );
      case Ok(:final valor):
        return _marcar(
          id: id,
          sugerido: RoteiroSugerido(
            visitas: r.pedidas,
            transporte: r.transporte,
            tipos: r.tipos,
            km: r.km,
            favoritos: r.favoritos,
            surpresa: r.surpresa,
          ),
          quando: quando,
          desistiu: desistiu,
          semFavorito: semFavorito,
          partida: r.partida,
          ficticio: r.ficticio,
          enviados: r.enviados,
          lugares: valor.lugares,
        );
    }
  });

  /// A parada foi aberta no calendário do aparelho.
  Future<Result<void>> enviou(String id, ParadaAgendada parada) =>
      _enfileirar(() async {
        final antes = state;
        if (antes is! RoteirosProntos) return Erro(_indisponivel);
        return _gravar([
          for (final r in antes.todos) r.id == id ? r.comEnvio(parada) : r,
        ]);
      });

  Future<Result<void>> apagar(String id) => _enfileirar(() async {
    final antes = state;
    if (antes is! RoteirosProntos) return Erro(_indisponivel);
    return _gravar([...antes.todos.where((r) => r.id != id)]);
  });

  /// O relógio pode repetir, e dois com o mesmo id virariam um só.
  String _idNovo(DateTime agora) {
    var id = agora.microsecondsSinceEpoch;
    if (state case final RoteirosProntos s) {
      while (s.comId('$id') != null) {
        id++;
      }
    }
    return '$id';
  }

  Future<Result<RoteiroAgendado>> _marcar({
    required String id,
    required RoteiroSugerido sugerido,
    required DiaEHora quando,
    required bool Function()? desistiu,
    required bool semFavorito,
    required Cidade? partida,
    required bool ficticio,
    required List<PontoInteresse> lugares,
    Set<Envio> enviados = const {},
  }) async {
    final antes = state;
    if (antes is! RoteirosProntos) return Erro(_indisponivel);
    final agora = ref.read(relogioProvider).agora();
    final doRoteiro = {for (final v in sugerido.visitas) v.lugar.id};
    final DateTime inicio;
    switch (validarQuando(
      dia: quando.dia,
      hora: quando.hora,
      minuto: quando.minuto,
      // O horário de verão pode ter mudado o fuso desde o último cálculo
      fusoMinutos: fusoDe([
        ...lugares.where((l) => doRoteiro.contains(l.id)),
        for (final v in sugerido.visitas) v.lugar,
      ]),
      agora: agora,
    )) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        inicio = valor;
    }
    final favoritos = sugerido.favoritos == null
        ? const <String>{}
        : await ref.read(favoritosNosRoteirosProvider)();
    final surpreende = sugerido.surpresa
        ? await ref.read(novidadeNosRoteirosProvider)()
        : (PontoInteresse _) => true;
    if (favoritos == null || surpreende == null) {
      // Sem eles, não dá para cumprir o que a pessoa respondeu
      return Erro(
        FalhaRoteiro(
          tr(
            "Couldn't open your favorites. Nothing was changed.",
            'Não foi possível abrir seus favoritos. Nada foi alterado.',
          ),
        ),
      );
    }
    final contexto = ref.read(contextoRoteirosProvider);
    final Calculado calculado;
    switch (calcularPara(
      inicio,
      sugerido,
      partida: partida,
      arredores: Arredores(
        lugares: lugares,
        filtro: contexto.filtro,
        gosto: contexto.gosto,
        favorito: (l) => favoritos.contains(l.id),
        surpreende: surpreende,
      ),
      semFavorito: semFavorito,
    )) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        calculado = valor;
    }
    final novo = RoteiroAgendado(
      id: id,
      inicio: inicio,
      paradas: calculado.paradas,
      pedidas: sugerido.visitas,
      retiradas: calculado.retiradas,
      partida: partida,
      transporte: sugerido.transporte,
      tipos: sugerido.tipos,
      km: sugerido.km,
      favoritos: sugerido.favoritos,
      surpresa: sugerido.surpresa,
      calculadoEm: agora,
      ficticio: ficticio,
      enviados: enviados,
    );
    final outros = [...antes.todos.where((r) => r.id != id)];
    final choque = outros.firstWhereOrNull(
      (r) => r.ficticio == ficticio && r.sobrepoe(novo),
    );
    if (choque != null) return Erro(_ocupado(choque));
    if (desistiu?.call() ?? false) {
      return Erro(
        FalhaRoteiro(tr('Nothing was changed.', 'Nada foi alterado.')),
      );
    }
    return switch (await _gravar([...outros, novo])) {
      Ok() => Ok(novo),
      Erro(:final falha) => Erro(falha),
    };
  }

  Future<Result<void>> _gravar(List<RoteiroAgendado> novos) async {
    final gravou = await ref.read(repositorioRoteirosProvider).gravar(novos);
    if (ref.mounted && gravou is Ok) state = RoteirosProntos(novos);
    return gravou;
  }

  Future<Result<T>> _enfileirar<T>(Future<Result<T>> Function() mudanca) {
    final resultado = _fila.then((_) => mudanca());
    // Uma gravação que quebrou não pode travar as próximas
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  Future<void> _ler() async {
    final lidos = await ref.read(repositorioRoteirosProvider).ler();
    if (!ref.mounted) return;
    state = switch (lidos) {
      Ok(:final valor) => RoteirosProntos(valor),
      Erro(:final falha) => RoteirosIndisponiveis(falha),
    };
  }

  /// Não diz de qual se trata: ele pode ter um lugar que a pessoa escondeu.
  static FalhaRoteiro _ocupado(RoteiroAgendado r) {
    final (de, ate) = (
      horaEscrita(r.inicio, r.fusoMinutos),
      horaEscrita(r.fim, r.fusoMinutos),
    );
    final dia = diaEscrito(r.dia);
    return FalhaRoteiro(
      tr(
        'You already have an itinerary on $dia, from $de to $ate. Choose another time.',
        'Você já tem um roteiro em $dia, das $de às $ate. Escolha outro '
            'horário.',
      ),
    );
  }

  static FalhaRoteiro get _indisponivel => FalhaRoteiro(
    tr(
      "Your itineraries aren't available right now.",
      'Seus roteiros não estão disponíveis agora.',
    ),
  );
}
