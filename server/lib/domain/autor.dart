import '../core/result.dart';

/// Quem comenta. As regras só conhecem o [id]; se ele vem de um aparelho ou de
/// uma conta é assunto de quem implementa [Autores].
final class Autor {
  const Autor(this.id);

  final String id;
}

abstract interface class Autores {
  /// Nulo se a credencial não vale.
  Future<Result<Autor?>> reconhecer(String credencial);
}

/// Cria uma identidade sem login. Devolve a credencial, que só o aparelho tem.
abstract interface class RegistroDeAparelhos {
  Future<Result<String>> registrar();
}
