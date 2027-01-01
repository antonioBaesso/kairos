import '../core/result.dart';

/// Quem comenta: um aparelho, sem login, ou uma conta com os aparelhos que a
/// pessoa levou para ela.
final class Autor {
  const Autor(this.id)
    : ehConta = false,
      confirmado = true,
      excluida = false,
      entrouHaPouco = false,
      aparelhos = const {};

  const Autor.conta(
    this.id, {
    this.confirmado = true,
    this.aparelhos = const {},
    this.excluida = false,
    this.entrouHaPouco = false,
  }) : ehConta = true;

  /// O token ainda não venceu, mas a pessoa já apagou a conta.
  final bool excluida;

  /// Digitou a senha há poucos minutos. Um token roubado não basta para
  /// excluir a conta.
  final bool entrouHaPouco;

  /// Com ele saem os comentários novos.
  final String id;
  final bool ehConta;
  final Set<String> aparelhos;

  /// Todos com que a pessoa já escreveu.
  Set<String> get ids => {id, ...aparelhos};

  /// Com o que foi escrito no aparelho [id], que não está em conta nenhuma.
  Autor noAparelho(String id) => Autor.conta(
    this.id,
    confirmado: confirmado,
    excluida: excluida,
    entrouHaPouco: entrouHaPouco,
    aparelhos: {...aparelhos, id},
  );

  bool escreveu(String autor) => autor == id || aparelhos.contains(autor);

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

  /// De que aparelho é a credencial e em que conta ele está. Nulo se ela não
  /// vale.
  Future<Result<({String id, String? conta})?>> conferir(String credencial);
}
