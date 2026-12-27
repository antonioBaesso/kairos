import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:riverpod/riverpod.dart';

final destinosProvider = Provider<RepositorioCidades>(
  (ref) => throw StateError('destinosProvider precisa ser injetado'),
);

final buscaDestinosProvider =
    NotifierProvider.autoDispose<BuscaDestinos, ResultadoDestinos>(
      BuscaDestinos.new,
    );

typedef ResultadoDestinos = ({String texto, List<Cidade> cidades});

final class BuscaDestinos extends Notifier<ResultadoDestinos> {
  @override
  ResultadoDestinos build() => _resultado('');

  void buscar(String texto) => state = _resultado(texto);

  ResultadoDestinos _resultado(String texto) =>
      (texto: texto, cidades: ref.read(destinosProvider).buscar(texto));
}
