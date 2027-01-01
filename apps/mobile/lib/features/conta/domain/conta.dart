import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

/// Quem entrou. O [email] só existe no aparelho e no provedor: o servidor do
/// Kairos nunca o recebe.
final class Conta {
  const Conta({
    required this.id,
    required this.email,
    required this.verificado,
  });

  final String id;
  final String email;

  /// A pessoa abriu o link que chegou no e-mail dela.
  final bool verificado;

  @override
  bool operator ==(Object other) =>
      other is Conta &&
      other.id == id &&
      other.email == email &&
      other.verificado == verificado;

  @override
  int get hashCode => Object.hash(id, email, verificado);

  /// Sem os dados: um objeto pode acabar escrito num registro.
  @override
  String toString() => 'Conta';
}

enum MotivoSemConta {
  emailEmUso,
  emailInvalido,
  senhaFraca,
  credencialInvalida,
  emailNaoVerificado,
  semConexao,
  muitasTentativas,
  sessaoExpirada,
  cancelada,

  /// Este app foi montado sem provedor de contas.
  indisponivel,
  foraDoAr,
}

final class FalhaConta extends Falha {
  const FalhaConta(this.motivo) : super('');

  final MotivoSemConta motivo;

  @override
  bool operator ==(Object other) =>
      other is FalhaConta && other.motivo == motivo;

  @override
  int get hashCode => motivo.hashCode;

  /// Na língua de agora, e não na de quando falhou.
  @override
  String get mensagem => switch (motivo) {
    MotivoSemConta.emailEmUso => tr(
      'This email already has an account. Sign in or reset your password.',
      'Este e-mail já tem uma conta. Entre nela ou recupere a senha.',
    ),
    MotivoSemConta.emailInvalido => tr(
      'Check the email address.',
      'Confira o endereço de e-mail.',
    ),
    MotivoSemConta.senhaFraca => tr(
      'This password is too easy to guess. Choose a longer one.',
      'Esta senha é fácil de adivinhar. Escolha uma mais longa.',
    ),
    // Não diz qual dos dois está errado: revelaria se o e-mail tem conta
    MotivoSemConta.credencialInvalida => tr(
      "The email or password isn't right.",
      'O e-mail ou a senha não conferem.',
    ),
    MotivoSemConta.emailNaoVerificado => tr(
      'Verify your email first. We sent you a link.',
      'Confirme o seu e-mail antes. Enviamos um link para você.',
    ),
    MotivoSemConta.semConexao => tr(
      'No connection. Check your internet and try again.',
      'Sem conexão. Confira sua internet e tente de novo.',
    ),
    MotivoSemConta.muitasTentativas => tr(
      'Too many tries in a row. Wait a while and try again.',
      'Muitas tentativas seguidas. Espere um pouco e tente de novo.',
    ),
    MotivoSemConta.sessaoExpirada => tr(
      'Your session has expired. Sign in again.',
      'Sua sessão terminou. Entre de novo.',
    ),
    MotivoSemConta.cancelada => tr(
      'Canceled. Nothing was changed.',
      'Cancelado. Nada mudou.',
    ),
    MotivoSemConta.indisponivel => tr(
      "Accounts aren't available in this version. Everything else works without one.",
      'As contas não estão disponíveis nesta versão. O resto do app funciona '
          'sem elas.',
    ),
    MotivoSemConta.foraDoAr => tr(
      'The account service is unavailable right now. Try again later.',
      'O serviço de contas está fora do ar agora. Tente mais tarde.',
    ),
  };
}

/// O mesmo endereço, escrito sempre do mesmo jeito.
String normalizarEmail(String email) => email.trim().toLowerCase();

/// Só descarta o que com certeza não é um endereço; quem confere é o provedor.
bool pareceEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$').hasMatch(normalizarEmail(email));

const minimoDaSenha = 8;

bool senhaCabe(String senha) => senha.length >= minimoDaSenha;

/// Quem já está na conta confirma só a senha: o recado de quem entra, sobre o
/// e-mail, confundiria.
final class SenhaErrada extends Falha {
  const SenhaErrada() : super('');

  @override
  String get mensagem => tr('Wrong password.', 'Senha errada.');
}
