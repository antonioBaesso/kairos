import 'package:riverpod/riverpod.dart';

import '../domain/cidade.dart';

final repositorioCidadesProvider = Provider<RepositorioCidades>(
  (ref) => throw StateError('repositorioCidadesProvider precisa ser injetado'),
);

final buscaCidadesProvider =
    NotifierProvider.autoDispose<BuscaCidades, ResultadoCidades>(
      BuscaCidades.new,
    );

typedef ResultadoCidades = ({String texto, List<Cidade> cidades});

final class BuscaCidades extends Notifier<ResultadoCidades> {
  @override
  ResultadoCidades build() => _resultado('');

  void buscar(String texto) => state = _resultado(texto);

  ResultadoCidades _resultado(String texto) => (
    texto: texto,
    cidades: ref.read(repositorioCidadesProvider).buscar(texto),
  );
}
