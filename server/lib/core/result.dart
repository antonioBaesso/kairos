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

final class NaoReconhecido extends Falha {
  const NaoReconhecido(super.mensagem);
}

/// Diferente de [Proibido] para o app saber o que dizer à pessoa.
final class EmailNaoConfirmado extends Falha {
  const EmailNaoConfirmado(super.mensagem);
}

/// O token é de uma conta que já foi apagada aqui.
final class ContaExcluida extends Falha {
  const ContaExcluida() : super('esta conta foi excluída');
}

/// A sessão vale, mas o pedido exige a senha de novo.
final class SenhaNecessaria extends Falha {
  const SenhaNecessaria(super.mensagem);
}

final class Proibido extends Falha {
  const Proibido(super.mensagem);
}

final class NaoEncontrado extends Falha {
  const NaoEncontrado(super.mensagem);
}

final class Conflito extends Falha {
  const Conflito(super.mensagem);
}

final class ContasIndisponiveis extends Falha {
  const ContasIndisponiveis(super.mensagem);
}

final class ComentariosIndisponiveis extends Falha {
  const ComentariosIndisponiveis(super.mensagem);
}
