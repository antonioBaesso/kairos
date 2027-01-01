import 'package:kairos/core/result.dart';

import '../domain/autenticacao.dart';
import '../domain/conta.dart';

/// Para o app montado sem provedor: nada entra, nada quebra.
final class AutenticacaoDesligada implements Autenticacao {
  const AutenticacaoDesligada();

  static const _falha = FalhaConta(MotivoSemConta.indisponivel);

  @override
  bool get disponivel => false;

  @override
  Stream<Conta?> get sessao => Stream.value(null);

  @override
  Future<Result<Conta>> criar(String email, String senha) async =>
      const Erro(_falha);

  @override
  Future<Result<Conta>> entrar(String email, String senha) async =>
      const Erro(_falha);

  @override
  Future<Result<void>> sair() async => const Erro(_falha);

  @override
  Future<Result<void>> recuperarSenha(String email) async => const Erro(_falha);

  @override
  Future<Result<void>> reenviarVerificacao() async => const Erro(_falha);

  @override
  Future<Result<Conta?>> atualizar() async => const Erro(_falha);

  @override
  Future<Result<String>> token({bool novo = false}) async => const Erro(_falha);

  @override
  Future<Result<void>> confirmarSenha(String senha) async => const Erro(_falha);

  @override
  Future<Result<void>> excluir() async => const Erro(_falha);
}
