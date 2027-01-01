import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import 'comentarios_do_lugar.dart';

sealed class EstadoLevar {
  const EstadoLevar();
}

/// Nada a levar, ou ainda não se sabe.
final class NadaALevar extends EstadoLevar {
  const NadaALevar();
}

final class PodeLevar extends EstadoLevar {
  const PodeLevar(
    this.quantos, {
    this.perguntar = true,
    this.levando = false,
    this.falha,
  });

  final int quantos;

  /// Falso depois de um "agora não": fica só o botão.
  final bool perguntar;
  final bool levando;
  final Falha? falha;
}

final class Levou extends EstadoLevar {
  const Levou(this.quantos);

  final int quantos;
}

/// Os comentários escritos neste aparelho antes de a pessoa entrar na conta.
final levarComentariosProvider =
    NotifierProvider.autoDispose<LevarComentarios, EstadoLevar>(
      LevarComentarios.new,
    );

final class LevarComentarios extends Notifier<EstadoLevar> {
  @override
  EstadoLevar build() {
    _conferir();
    return const NadaALevar();
  }

  Future<void> _conferir() async {
    final guardados = ref.read(comentariosGuardadosProvider);
    final r = await ref
        .read(repositorioComentariosProvider(false))
        .noAparelho();
    final depois = await guardados.deixouParaDepois();
    if (!ref.mounted) return;
    // Sem conexão não se pergunta; ao abrir a tela de novo, confere outra vez
    if (r case Ok(:final valor) when valor > 0) {
      state = PodeLevar(valor, perguntar: !depois);
    }
  }

  Future<void> agoraNao() async {
    if (state case PodeLevar(:final quantos, levando: false)) {
      state = PodeLevar(quantos, perguntar: false);
      await ref.read(comentariosGuardadosProvider).deixarParaDepois();
    }
  }

  Future<void> levar() async {
    final antes = state;
    if (antes is! PodeLevar || antes.levando) return;
    state = PodeLevar(antes.quantos, perguntar: antes.perguntar, levando: true);
    // Fechar a tela não interrompe
    final vivo = ref.keepAlive();
    final r = await ref
        .read(repositorioComentariosProvider(false))
        .levarParaConta();
    vivo.close();
    if (!ref.mounted) return;
    switch (r) {
      case Ok(:final valor):
        state = Levou(valor);
        // Os que estavam na tela como de outra pessoa agora são dela
        ref.invalidate(comentariosDoLugarProvider);
      case Erro(:final falha):
        state = PodeLevar(
          antes.quantos,
          perguntar: antes.perguntar,
          falha: falha,
        );
    }
  }
}
