import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';

final class FalhaPreferencias extends Falha {
  const FalhaPreferencias()
    : super('Não foi possível guardar a escolha no aparelho. Tente de novo.');
}

/// As escolhas da pessoa, guardadas no aparelho.
abstract interface class RepositorioPreferencias {
  /// O padrão quando não há nada guardado ou não dá para ler.
  Future<FiltroLugares> ler();
  Future<Result<void>> gravar(FiltroLugares filtro);
}
