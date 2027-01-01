import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/autenticacao.dart';
import 'minha_conta.dart';

typedef EstadoFormulario = ({bool enviando, Falha? falha});

/// Um envio por vez, da tela que está aberta. Fechada a tela, a resposta que
/// chegar não mexe em mais nada; quem entrou aparece em `minhaContaProvider`.
final formularioDaContaProvider =
    NotifierProvider.autoDispose<FormularioDaConta, EstadoFormulario>(
      FormularioDaConta.new,
    );

final class FormularioDaConta extends Notifier<EstadoFormulario> {
  @override
  EstadoFormulario build() => (enviando: false, falha: null);

  Future<bool> criar(String email, String senha) =>
      enviar((a) => a.criar(email, senha));

  Future<bool> entrar(String email, String senha) =>
      enviar((a) => a.entrar(email, senha));

  /// Verdadeiro se deu certo e a tela ainda está aberta.
  Future<bool> enviar(
    Future<Result<Object?>> Function(Autenticacao autenticacao) pedir,
  ) async {
    if (state.enviando) return false;
    state = (enviando: true, falha: null);
    final r = await pedir(ref.read(autenticacaoProvider));
    if (!ref.mounted) return false;
    state = (
      enviando: false,
      falha: switch (r) {
        Ok() => null,
        Erro(:final falha) => falha,
      },
    );
    return r is Ok;
  }
}
