import '../core/result.dart';

/// Quem comenta. As regras só conhecem o [id]; se ele vem de um aparelho ou de
/// uma conta é assunto de quem implementa [Autores].
final class Autor {
  const Autor(this.id, {this.confirmado = true});

  final String id;

  /// Falso para a conta que ainda não confirmou o e-mail: lê, mas não escreve.
  final bool confirmado;
}

abstract interface class Autores {
  /// Nulo se a credencial não vale e é como não mandar nenhuma. Falha, com
  /// [NaoReconhecido], se é a de uma conta que a pessoa precisa renovar.
  Future<Result<Autor?>> reconhecer(String credencial);
}

/// Cria uma identidade sem login. Devolve a credencial, que só o aparelho tem.
abstract interface class RegistroDeAparelhos {
  Future<Result<String>> registrar();
}
