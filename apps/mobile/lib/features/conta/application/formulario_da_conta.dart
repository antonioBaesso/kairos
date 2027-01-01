import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/autenticacao.dart';
import '../domain/conta.dart';
import 'esperas.dart';
import 'minha_conta.dart';

enum Formulario { entrar, criar, senha, confirmacao }

typedef EstadoFormulario = ({bool enviando, Falha? falha, bool enviado});

/// Um envio por vez em cada formulário. Fechada a tela, a resposta que chegar
/// não mexe em mais nada; quem entrou aparece em `minhaContaProvider`.
final formularioDaContaProvider = NotifierProvider.autoDispose
    .family<FormularioDaConta, EstadoFormulario, Formulario>(
      FormularioDaConta.new,
    );

final class FormularioDaConta extends Notifier<EstadoFormulario> {
  FormularioDaConta(this.formulario);

  final Formulario formulario;

  @override
  EstadoFormulario build() => (enviando: false, falha: null, enviado: false);

  Future<bool> criar(String email, String senha) => _enviar(
    (a) => a.criar(email, senha),
    // O cadastro já pede o e-mail de confirmação
    email: EmailDaConta.confirmacao,
  );

  Future<bool> entrar(String email, String senha) =>
      _enviar((a) => a.entrar(email, senha));

  Future<bool> recuperarSenha(String email) =>
      _enviar((a) => a.recuperarSenha(email), email: EmailDaConta.senha);

  Future<bool> reenviarConfirmacao() =>
      _enviar((a) => a.reenviarVerificacao(), email: EmailDaConta.confirmacao);

  /// Verdadeiro se deu certo e a tela ainda está aberta. Com [email], conta a
  /// espera para pedir outro.
  Future<bool> _enviar(
    Future<Result<Object?>> Function(Autenticacao autenticacao) pedir, {
    EmailDaConta? email,
  }) async {
    if (state.enviando) return false;
    state = (enviando: true, falha: null, enviado: false);
    final enviados = ref.read(emailsEnviadosProvider.notifier);
    final r = await pedir(ref.read(autenticacaoProvider));
    final falha = switch (r) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
    // Insistir depois de "muitas tentativas" só aumentaria a espera
    if (email != null &&
        (falha == null ||
            falha == const FalhaConta(MotivoSemConta.muitasTentativas))) {
      enviados.marcar(email);
    }
    if (!ref.mounted) return false;
    state = (enviando: false, falha: falha, enviado: falha == null);
    return falha == null;
  }
}
