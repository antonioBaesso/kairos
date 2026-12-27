/// Resultado de uma operação que pode falhar de forma esperada.
/// Exceção fica reservada para defeito.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.valor);

  final T valor;
}

final class Erro<T> extends Result<T> {
  const Erro(this.falha);

  final Falha falha;
}

/// Falha esperada, com uma mensagem que pode ir para quem chamou.
sealed class Falha {
  const Falha(this.mensagem);

  final String mensagem;
}

final class PedidoInvalido extends Falha {
  const PedidoInvalido(super.mensagem);
}

final class FonteIndisponivel extends Falha {
  const FonteIndisponivel(super.mensagem);
}

final class AssistenteIndisponivel extends Falha {
  const AssistenteIndisponivel(super.mensagem);
}
