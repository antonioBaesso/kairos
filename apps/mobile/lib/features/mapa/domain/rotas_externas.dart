import 'package:kairos/core/result.dart';

import 'ponto_interesse.dart';

final class FalhaRota extends Falha {
  const FalhaRota()
    : super('Não foi possível abrir o app de mapas neste aparelho.');
}

/// Leva a pessoa ao app de mapas do aparelho.
abstract interface class AppDeMapas {
  Future<Result<void>> comoChegar(PontoInteresse lugar);
}
