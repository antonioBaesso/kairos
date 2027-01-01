import 'package:kairos/core/result.dart';

import 'conta.dart';

/// Quem cuida de senha, sessão e e-mails. Só `data/` sabe qual é o provedor.
///
/// Toda falha é uma `FalhaConta`.
abstract interface class Autenticacao {
  /// Falso se este app foi montado sem contas.
  bool get disponivel;

  /// A de agora e, depois, cada mudança. Nula para quem não entrou.
  Stream<Conta?> get sessao;

  /// Já entra na conta criada e pede o e-mail de confirmação.
  Future<Result<Conta>> criar(String email, String senha);
  Future<Result<Conta>> entrar(String email, String senha);
  Future<Result<void>> sair();

  /// Dá certo exista ou não a conta: a resposta não revela quem tem uma.
  Future<Result<void>> recuperarSenha(String email);
  Future<Result<void>> reenviarVerificacao();

  /// Pergunta ao provedor como a conta está. Nula para quem não entrou.
  Future<Result<Conta?>> atualizar();

  /// Prova ao servidor quem é a pessoa. Com [novo], não usa o guardado.
  Future<Result<String>> token({bool novo = false});

  /// Confere de novo quem está com o aparelho, antes de algo sem volta.
  Future<Result<void>> confirmarSenha(String senha);

  /// Pede [confirmarSenha] há pouco tempo; senão, `sessaoExpirada`.
  Future<Result<void>> excluir();
}
