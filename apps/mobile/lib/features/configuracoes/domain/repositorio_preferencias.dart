import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';

final class FalhaPreferencias extends Falha {
  FalhaPreferencias()
    : super(
        tr(
          "Couldn't save your choice on this device. Try again.",
          'Não foi possível guardar a escolha no aparelho. Tente de novo.',
        ),
      );
}

/// As escolhas da pessoa, guardadas no aparelho.
abstract interface class RepositorioPreferencias {
  /// O padrão quando não há nada guardado ou não dá para ler.
  Future<FiltroLugares> ler();
  Future<Result<void>> gravar(FiltroLugares filtro);
}
