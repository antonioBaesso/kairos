import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/resumo.dart';
import '../domain/tela_inicial.dart';

final telaInicialProvider = Provider<TelaInicial>(
  (ref) => throw StateError('telaInicialProvider precisa ser injetado'),
);

/// Os roteiros são nulos enquanto não foram lidos.
typedef ContextoDoWidget = ({
  List<RoteiroAgendado>? roteiros,
  FiltroLugares filtro,
  bool demonstracao,
});

/// Ligado em `app/`.
final contextoDoWidgetProvider = Provider<ContextoDoWidget>(
  (ref) => throw StateError('contextoDoWidgetProvider precisa ser injetado'),
);

/// Enquanto alguém o observa, o widget acompanha o app: a cada mudança nos
/// roteiros ou nas preferências, e quando o app aparece ou some.
final manterWidgetProvider = NotifierProvider<ManterWidget, void>(
  ManterWidget.new,
);

final class ManterWidget extends Notifier<void> {
  Future<void> _fila = Future.value();

  @override
  void build() {
    ref.watch(appVisivelProvider);
    ref.watch(contextoDoWidgetProvider);
    atualizar();
  }

  /// Também depois de trocar a língua, que muda o que está escrito.
  void atualizar() {
    final (:roteiros, :filtro, :demonstracao) = ref.read(
      contextoDoWidgetProvider,
    );
    if (roteiros == null) return;
    final resumo = ResumoDoWidget.de(
      roteiros,
      filtro: filtro,
      agora: ref.read(relogioProvider).agora(),
      demonstracao: demonstracao,
    ).paraJson();
    final tela = ref.read(telaInicialProvider);
    // Uma de cada vez: o que fica é sempre o mais novo
    _fila = _fila.then((_) => tela.mostrar(resumo));
  }
}
