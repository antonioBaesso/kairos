import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tela_sem_captura.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/formulario_da_conta.dart';
import '../domain/conta.dart';
import 'campos_da_conta.dart';
import 'sobre_a_demonstracao.dart';

/// Entrar ou, com [criar], fazer uma conta. Ao dar certo, volta para a tela de
/// onde a pessoa veio.
class TelaEntrar extends ConsumerStatefulWidget {
  const TelaEntrar({this.criar = false, super.key});

  final bool criar;

  @override
  ConsumerState<TelaEntrar> createState() => _TelaEntrarState();
}

class _TelaEntrarState extends ConsumerState<TelaEntrar> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _repetida = TextEditingController();
  final _focoRepetida = FocusNode();

  late final _formulario = formularioDaContaProvider(
    widget.criar ? Formulario.criar : Formulario.entrar,
  );

  /// Os avisos só aparecem depois da primeira tentativa.
  bool _tentou = false;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    _repetida.dispose();
    _focoRepetida.dispose();
    super.dispose();
  }

  String? get _erroEmail => pareceEmail(_email.text)
      ? null
      : const FalhaConta(MotivoSemConta.emailInvalido).mensagem;

  String? get _erroSenha => widget.criar
      ? (senhaCabe(_senha.text)
            ? null
            : tr(
                'Use at least $minimoDaSenha characters.',
                'Use ao menos $minimoDaSenha caracteres.',
              ))
      : (_senha.text.isEmpty
            ? tr('Type your password.', 'Digite a sua senha.')
            : null);

  String? get _erroRepetida => !widget.criar || _repetida.text == _senha.text
      ? null
      : tr("The passwords don't match.", 'As senhas não são iguais.');

  Future<void> _enviar() async {
    setState(() => _tentou = true);
    if ((_erroEmail ?? _erroSenha ?? _erroRepetida) != null) return;
    final formulario = ref.read(_formulario.notifier);
    final deuCerto = widget.criar
        ? await formulario.criar(_email.text, _senha.text)
        : await formulario.entrar(_email.text, _senha.text);
    if (!deuCerto || !mounted) return;
    // Só agora o gerenciador de senhas oferece guardar: a senha vale
    TextInput.finishAutofillContext();
    if (ModalRoute.of(context)?.isCurrent ?? false) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final (:enviando, :falha, enviado: _) = ref.watch(_formulario);
    final textos = Theme.of(context).textTheme;
    final criar = widget.criar;
    return TelaSemCaptura(
      child: Pagina(
        titulo: criar
            ? tr('Create account', 'Criar conta')
            : tr('Sign in', 'Entrar'),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Espacos.md),
                child: AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: ListenableBuilder(
                    listenable: Listenable.merge([_email, _senha, _repetida]),
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Espacos.sm,
                      children: [
                        const SobreADemonstracao(),
                        if (criar)
                          Text(
                            tr(
                              'Your email and password go straight to Firebase, by Google, which takes care of the accounts. Kairos does not store them. Your favorites, trips and itineraries stay on this phone.',
                              'O seu e-mail e a sua senha vão direto para o '
                                  'Firebase, do Google, que cuida das contas. O '
                                  'Kairos não os guarda. Favoritos, viagens e '
                                  'roteiros continuam só neste celular.',
                            ),
                            style: textos.bodyMedium,
                          ),
                        CampoEmail(
                          controle: _email,
                          enviando: enviando,
                          erro: _tentou ? _erroEmail : null,
                        ),
                        CampoSenha(
                          controle: _senha,
                          enviando: enviando,
                          rotulo: tr('Password', 'Senha'),
                          nova: criar,
                          ajuda: criar
                              ? tr(
                                  'At least $minimoDaSenha characters',
                                  'Ao menos $minimoDaSenha caracteres',
                                )
                              : null,
                          erro: _tentou ? _erroSenha : null,
                          proximo: criar ? _focoRepetida : null,
                          aoConfirmar: criar ? null : _enviar,
                        ),
                        if (criar)
                          CampoSenha(
                            controle: _repetida,
                            foco: _focoRepetida,
                            enviando: enviando,
                            rotulo: tr('Repeat the password', 'Repita a senha'),
                            nova: true,
                            erro: _tentou ? _erroRepetida : null,
                            aoConfirmar: _enviar,
                          ),
                        FilledButton(
                          onPressed: enviando ? null : _enviar,
                          child: Text(
                            enviando
                                ? tr('Sending…', 'Enviando…')
                                : criar
                                ? tr('Create account', 'Criar conta')
                                : tr('Sign in', 'Entrar'),
                          ),
                        ),
                        if (!criar)
                          TextButton(
                            onPressed: enviando
                                ? null
                                : () => context.push(
                                    Caminhos.recuperarSenha,
                                    extra: _email.text.trim(),
                                  ),
                            child: Text(
                              tr('I forgot my password', 'Esqueci minha senha'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        TextButton(
                          onPressed: enviando
                              ? null
                              : () => context.pushReplacement(
                                  criar ? Caminhos.entrar : Caminhos.criarConta,
                                ),
                          child: Text(
                            criar
                                ? tr(
                                    'I already have an account',
                                    'Já tenho uma conta',
                                  )
                                : tr(
                                    "I don't have an account yet",
                                    'Ainda não tenho conta',
                                  ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RecadoErro(falha?.mensagem),
          ],
        ),
      ),
    );
  }
}
