import 'dart:async';

import '../core/result.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'buscar_pontos.dart';

sealed class Novidade {
  const Novidade();
}

/// Conferido agora, e tudo continua como estava.
final class SemMudancas extends Novidade {
  const SemMudancas();
}

final class PontosMudaram extends Novidade {
  const PontosMudaram({
    required this.alterados,
    required this.removidos,
    required this.atualizadoEm,
  });

  /// Lugares novos ou com algum campo diferente.
  final List<PontoAgora> alterados;
  final List<String> removidos;
  final DateTime atualizadoEm;
}

/// Confere a área de tempos em tempos e avisa só o que mudou.
final class AcompanharPontos {
  const AcompanharPontos(
    this.buscar, {
    this.intervalo = const Duration(seconds: 15),
  });

  final BuscarPontos buscar;
  final Duration intervalo;

  /// Começa a conferir quando alguém escuta e para quando deixa de escutar.
  /// Termina se a fonte sair do ar; quem escuta deve pedir de novo.
  Stream<Novidade> call(
    Area area,
    Set<Categoria> categorias, {
    required PontosEncontrados desde,
  }) {
    var antes = _porId(desde);
    Timer? proxima;
    late final StreamController<Novidade> saida;
    late final void Function() agendar;

    Future<void> conferir() async {
      try {
        final r = await buscar(area, categorias);
        if (!saida.hasListener) return;
        switch (r) {
          case Ok(:final valor):
            final depois = _porId(valor);
            saida.add(_comparar(antes, depois, valor.atualizadoEm));
            antes = depois;
            if (!saida.isPaused) agendar();
          case Erro():
            await saida.close();
        }
      } catch (e, pilha) {
        // Defeito: quem escuta decide como registrar
        if (!saida.hasListener) return;
        saida.addError(e, pilha);
        await saida.close();
      }
    }

    void parar() => proxima?.cancel();
    agendar = () {
      parar();
      proxima = Timer(intervalo, conferir);
    };
    saida = StreamController(
      onListen: agendar,
      onPause: parar,
      onResume: agendar,
      onCancel: parar,
    );
    return saida.stream;
  }

  static Map<String, PontoAgora> _porId(PontosEncontrados r) => {
    for (final p in r.pontos) p.ponto.id: p,
  };

  static Novidade _comparar(
    Map<String, PontoAgora> antes,
    Map<String, PontoAgora> depois,
    DateTime atualizadoEm,
  ) {
    final alterados = [
      for (final MapEntry(:key, :value) in depois.entries)
        if (antes[key] != value) value,
    ];
    final removidos = [
      for (final id in antes.keys)
        if (!depois.containsKey(id)) id,
    ];
    return alterados.isEmpty && removidos.isEmpty
        ? const SemMudancas()
        : PontosMudaram(
            alterados: alterados,
            removidos: removidos,
            atualizadoEm: atualizadoEm,
          );
  }
}
