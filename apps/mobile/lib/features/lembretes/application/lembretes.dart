import 'package:collection/collection.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/lembrete.dart';

final notificadorProvider = Provider<Notificador>(
  (ref) => throw StateError('notificadorProvider precisa ser injetado'),
);

final repositorioLembretesProvider = Provider<RepositorioLembretes>(
  (ref) =>
      throw StateError('repositorioLembretesProvider precisa ser injetado'),
);

/// Os roteiros são nulos enquanto não foram lidos.
typedef ContextoDosLembretes = ({
  List<RoteiroAgendado>? roteiros,
  FiltroLugares filtro,
});

/// Ligado em `app/`.
final contextoDosLembretesProvider = Provider<ContextoDosLembretes>(
  (ref) =>
      throw StateError('contextoDosLembretesProvider precisa ser injetado'),
);

/// A escolha da pessoa e a do sistema: só avisa quando as duas deixam.
typedef EstadoDosLembretes = ({bool ligados, bool permitido});

/// Nulo enquanto não se sabe.
final lembretesProvider = NotifierProvider<Lembretes, EstadoDosLembretes?>(
  Lembretes.new,
);

final class Lembretes extends Notifier<EstadoDosLembretes?> {
  late Future<void> _leitura;

  Notificador get _notificador => ref.read(notificadorProvider);

  @override
  EstadoDosLembretes? build() {
    // A permissão pode ter mudado nos ajustes do aparelho
    ref.listen(appVisivelProvider, (_, visivel) {
      if (visivel) _conferir();
    });
    _leitura = Future.microtask(() async {
      final ligados = await ref.read(repositorioLembretesProvider).ligados();
      final permitido = await _notificador.permitido();
      if (ref.mounted) state = (ligados: ligados, permitido: permitido);
    });
    return null;
  }

  Future<void> _conferir() async {
    await _leitura;
    final permitido = await _notificador.permitido();
    if (!ref.mounted) return;
    if (state case final s?) state = (ligados: s.ligados, permitido: permitido);
  }

  /// Ligar pede a permissão do sistema.
  Future<Result<void>> mudar({required bool ligar}) async {
    await _leitura;
    final gravou = await ref
        .read(repositorioLembretesProvider)
        .gravar(ligados: ligar);
    if (gravou is Erro || !ref.mounted) return gravou;
    state = (ligados: ligar, permitido: state?.permitido ?? false);
    return ligar ? _pedir() : const Ok(null);
  }

  /// A hora de pedir: a pessoa acabou de marcar algo de que quer ser lembrada.
  Future<void> agendouRoteiro() async {
    await _leitura;
    if (!ref.mounted) return;
    if (state case (ligados: true, permitido: false)) await _pedir();
  }

  Future<Result<void>> _pedir() async {
    final permitido = await _notificador.pedirPermissao();
    if (ref.mounted) {
      state = (ligados: state?.ligados ?? true, permitido: permitido);
    }
    return permitido ? const Ok(null) : Erro(SemPermissao());
  }
}

/// Enquanto alguém o observa, os avisos do aparelho acompanham os roteiros:
/// reagendar muda o aviso, e apagar o tira.
final manterLembretesProvider = NotifierProvider<ManterLembretes, void>(
  ManterLembretes.new,
);

final class ManterLembretes extends Notifier<void> {
  Future<void> _fila = Future.value();
  List<Lembrete>? _marcados;

  @override
  void build() {
    ref.watch(appVisivelProvider);
    ref.watch(contextoDosLembretesProvider);
    ref.watch(lembretesProvider);
    atualizar();
  }

  /// Também depois de trocar a língua, que muda o que está escrito.
  void atualizar() {
    final (:roteiros, :filtro) = ref.read(contextoDosLembretesProvider);
    final escolha = ref.read(lembretesProvider);
    if (roteiros == null || escolha == null) return;
    final novos = escolha.ligados && escolha.permitido
        ? lembretesDe(
            roteiros,
            filtro: filtro,
            agora: ref.read(relogioProvider).agora(),
          )
        : const <Lembrete>[];
    if (const ListEquality<Lembrete>().equals(novos, _marcados)) return;
    _marcados = novos;
    final notificador = ref.read(notificadorProvider);
    // Uma troca de cada vez: o que fica é sempre o mais novo
    _fila = _fila.then((_) async {
      final marcou = await notificador.trocar(novos);
      // Da próxima vez, tenta de novo
      if (!marcou && identical(_marcados, novos)) _marcados = null;
    });
  }
}
