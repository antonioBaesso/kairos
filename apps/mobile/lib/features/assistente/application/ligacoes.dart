import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/plano.dart';

final assistenteProvider = Provider<Assistente>(
  (ref) => throw StateError('assistenteProvider precisa ser injetado'),
);

final planejadorProvider = Provider<Planejador>(
  (ref) => throw StateError('planejadorProvider precisa ser injetado'),
);

/// A pessoa quer ver lugares adultos. Ligado em `app/`.
final adultosLigadosProvider = Provider((ref) => false);

/// A cidade que a pessoa escolheu, para lembrar o transporte dela. Nulo onde
/// ela está. Ligado em `app/`.
final cidadeDoTransporteProvider = Provider<String?>((ref) => null);

/// Os ids dos favoritos que a pessoa pode ver, do mais perto ao mais longe.
/// Nulo se não der para abri-los. Ligado em `app/`.
final favoritosDaPessoaProvider = Provider<Future<List<String>?> Function()>(
  (ref) =>
      () async => const [],
);

/// O que está no mapa agora. Ligado em `app/`.
final noMapaProvider = Provider<NoMapa>(
  (ref) => throw StateError('noMapaProvider precisa ser injetado'),
);

typedef NoMapa = ({
  /// Nulo sem localização.
  Coordenada? centro,

  /// A cidade que a pessoa escolheu explorar. Nulo onde ela está.
  String? cidade,
  List<PontoInteresse> lugares,
  bool demonstracao,
});
