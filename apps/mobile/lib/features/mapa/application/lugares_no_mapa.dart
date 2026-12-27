import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/coordenada.dart';
import '../domain/lugares_proximos.dart';
import 'local_atual.dart';

final repositorioLugaresProvider = Provider<RepositorioLugares>(
  (ref) => throw StateError('repositorioLugaresProvider precisa ser injetado'),
);

final lugaresNoMapaProvider = NotifierProvider<LugaresNoMapa, EstadoLugares>(
  LugaresNoMapa.new,
);

sealed class EstadoLugares {
  const EstadoLugares();
}

final class LugaresCarregando extends EstadoLugares {
  const LugaresCarregando();
}

final class LugaresProntos extends EstadoLugares {
  const LugaresProntos(this.dados);

  final LugaresProximos dados;
}

final class LugaresIndisponiveis extends EstadoLugares {
  const LugaresIndisponiveis(this.falha);

  final Falha falha;
}

/// Lugares em volta do centro do mapa. Recomeça quando o centro muda.
final class LugaresNoMapa extends Notifier<EstadoLugares> {
  @override
  EstadoLugares build() {
    final centro = ref.watch(
      localAtualProvider.select((l) => l is LocalPronto ? l.centro : null),
    );
    // O estado inicial precisa existir antes de a busca mudá-lo
    if (centro != null) {
      final desta = ref;
      Future.microtask(() => _buscar(centro, desta));
    }
    return const LugaresCarregando();
  }

  void tentarDeNovo() => ref.invalidateSelf();

  /// [desta] deixa de valer quando o centro muda, e a resposta é descartada.
  Future<void> _buscar(Coordenada centro, Ref desta) async {
    if (!desta.mounted) return;
    final resposta = await desta
        .read(repositorioLugaresProvider)
        .buscar(centro);
    if (!desta.mounted) return;
    state = switch (resposta) {
      Ok(:final valor) => LugaresProntos(valor),
      Erro(:final falha) => LugaresIndisponiveis(falha),
    };
  }
}
