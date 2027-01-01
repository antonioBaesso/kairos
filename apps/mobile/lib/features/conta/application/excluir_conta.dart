import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/conta.dart';
import 'minha_conta.dart';

/// Apaga no servidor o que a conta escreveu. Ligado em `app/`.
final apagarNoServidorProvider = Provider<Future<Result<void>> Function()>(
  (ref) =>
      () async => const Ok(null),
);

sealed class EstadoExclusao {
  const EstadoExclusao();
}

final class AntesDeExcluir extends EstadoExclusao {
  const AntesDeExcluir({
    this.excluindo = false,
    this.falha,
    this.comentariosApagados = false,
  });

  final bool excluindo;
  final Falha? falha;

  /// O servidor já apagou, mas o login ainda existe: falta repetir.
  final bool comentariosApagados;
}

final class ContaExcluida extends EstadoExclusao {
  const ContaExcluida();
}

final excluirContaProvider =
    NotifierProvider.autoDispose<ExcluirConta, EstadoExclusao>(
      ExcluirConta.new,
    );

final class ExcluirConta extends Notifier<EstadoExclusao> {
  @override
  EstadoExclusao build() => const AntesDeExcluir();

  /// Primeiro a senha, depois os dados no servidor e por fim o login. Nessa
  /// ordem, uma falha no meio deixa a pessoa com como tentar de novo.
  Future<void> excluir(String senha) async {
    final antes = state;
    if (antes is! AntesDeExcluir || antes.excluindo) return;
    var apagados = antes.comentariosApagados;
    state = AntesDeExcluir(excluindo: true, comentariosApagados: apagados);
    // Sair da tela não deixa a exclusão pela metade
    final vivo = ref.keepAlive();
    final autenticacao = ref.read(autenticacaoProvider);
    final apagarNoServidor = ref.read(apagarNoServidorProvider);

    Future<Result<void>> tudo() async {
      final confirmada = await autenticacao.confirmarSenha(senha);
      if (confirmada is Erro) return confirmada;
      final apagado = await apagarNoServidor();
      if (apagado is Erro) return apagado;
      apagados = true;
      return autenticacao.excluir();
    }

    final r = await tudo();
    vivo.close();
    if (!ref.mounted) return;
    state = switch (r) {
      Ok() => const ContaExcluida(),
      Erro(:final falha) => AntesDeExcluir(
        // Aqui só a senha pode estar errada: o e-mail é o da conta
        falha: falha == const FalhaConta(MotivoSemConta.credencialInvalida)
            ? const SenhaErrada()
            : falha,
        comentariosApagados: apagados,
      ),
    };
  }
}
