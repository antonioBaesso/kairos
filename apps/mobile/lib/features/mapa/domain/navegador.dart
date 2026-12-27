import 'package:kairos/core/result.dart';

final class FalhaPagina extends Falha {
  const FalhaPagina() : super('Não foi possível abrir a página da foto.');
}

/// Abre uma página fora do app.
abstract interface class Navegador {
  Future<Result<void>> abrir(Uri pagina);
}
