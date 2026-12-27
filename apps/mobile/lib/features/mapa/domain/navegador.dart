import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

final class FalhaPagina extends Falha {
  FalhaPagina()
    : super(tr("Couldn't open the page.", 'Não foi possível abrir a página.'));
}

/// Abre uma página fora do app.
abstract interface class Navegador {
  Future<Result<void>> abrir(Uri pagina);
}
