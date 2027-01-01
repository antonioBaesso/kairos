import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/plano.dart';
import '../domain/tema.dart';

final repositorioMemoriaProvider = Provider<RepositorioMemoria>(
  (ref) => throw StateError('repositorioMemoriaProvider precisa ser injetado'),
);

final memoriaProvider = NotifierProvider<MemoriaDaPessoa, Memoria>(
  MemoriaDaPessoa.new,
);

final class MemoriaDaPessoa extends Notifier<Memoria> {
  late Future<void> _leitura;

  /// Uma gravação por vez, para uma não apagar a outra.
  Future<void> _fila = Future.value();

  @override
  Memoria build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _leitura = Future.microtask(() async {
      final guardada = await ref.read(repositorioMemoriaProvider).ler();
      if (ref.mounted) state = guardada;
    });
    return const Memoria();
  }

  /// A memória, depois de lida do aparelho.
  Future<Memoria> pronta() async {
    await _leitura;
    return state;
  }

  Future<Result<void>> aprender(Iterable<String> gostos) =>
      _mudar((m) => m.comGostos(gostos));

  Future<Result<void>> esquecer(String gosto) =>
      _mudar((m) => m.semGosto(gosto));

  /// Sem [cidade], é o de onde a pessoa está.
  Future<Result<void>> preferir(Transporte? transporte, {String? cidade}) =>
      _mudar((m) => m.comTransporte(transporte, cidade: cidade));

  Future<Result<void>> lembrarPorCidade({required bool ligado}) =>
      _mudar((m) => m.comTransportePorCidade(ligado: ligado));

  /// Desfaz o que uma conversa ensinou.
  Future<Result<void>> desaprender(Set<String> gostos, Map<Tema, int> pontos) =>
      gostos.isEmpty && pontos.isEmpty
      ? Future.value(const Ok(null))
      : _mudar(
          (m) => gostos.fold(m.semEscolhas(pontos), (m, g) => m.semGosto(g)),
        );

  /// Quanto mais a escolha custa à pessoa, mais [pontos] ela vale.
  Future<Result<void>> escolheu(Set<Tema> temas, int pontos) async =>
      temas.isEmpty
      ? const Ok(null)
      : await _mudar((m) => m.comEscolha(temas, pontos));

  /// Lugar adulto fica de fora: é assunto íntimo, e ninguém pediu para lembrar.
  Future<Result<void>> escolheuLugar(PontoInteresse lugar, int pontos) =>
      escolheu(lugar.adulto ? const {} : Tema.doLugar(lugar), pontos);

  Future<Result<void>> esquecerCostume(Tema tema) =>
      _mudar((m) => m.semCostume(tema));

  Future<Result<void>> sugeriu(String id) => _mudar((m) => m.comSugerido(id));

  /// A opção do transporte fica: é uma configuração, e não uma lembrança.
  Future<Result<void>> esquecerTudo() =>
      _mudar((m) => Memoria(transportePorCidade: m.transportePorCidade));

  /// Só muda a tela depois de gravar: o que aparece está mesmo guardado.
  Future<Result<void>> _mudar(Memoria Function(Memoria) mudanca) {
    final resultado = _fila.then((_) async {
      final nova = mudanca(await pronta());
      final gravou = await ref.read(repositorioMemoriaProvider).gravar(nova);
      if (ref.mounted && gravou is Ok) state = nova;
      return gravou;
    });
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }
}
