/// Resultado de uma operação que pode falhar de forma esperada.
/// Exceção fica reservada para defeito.
sealed class Result<T> {
  const Result();

  Result<R> mapear<R>(R Function(T valor) transformar) => switch (this) {
    Ok(:final valor) => Ok(transformar(valor)),
    Erro(:final falha) => Erro(falha),
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.valor);

  final T valor;

  @override
  bool operator ==(Object other) =>
      other is Ok<T> &&
      other.runtimeType == runtimeType &&
      other.valor == valor;

  @override
  int get hashCode => Object.hash(Ok, valor);
}

final class Erro<T> extends Result<T> {
  const Erro(this.falha);

  final Falha falha;

  @override
  bool operator ==(Object other) =>
      other is Erro<T> &&
      other.runtimeType == runtimeType &&
      other.falha == falha;

  @override
  int get hashCode => Object.hash(Erro, falha);
}

/// Falha esperada, com uma mensagem que pode ir para a tela.
abstract class Falha {
  const Falha(this.mensagem);

  final String mensagem;

  @override
  bool operator ==(Object other) =>
      other is Falha &&
      other.runtimeType == runtimeType &&
      other.mensagem == mensagem;

  @override
  int get hashCode => Object.hash(runtimeType, mensagem);
}

final class FalhaConfiguracao extends Falha {
  const FalhaConfiguracao(super.mensagem);
}
