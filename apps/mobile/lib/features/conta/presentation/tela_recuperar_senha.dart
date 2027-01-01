import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/esperas.dart';
import '../application/formulario_da_conta.dart';
import '../domain/conta.dart';
import 'campos_da_conta.dart';
import 'sobre_a_demonstracao.dart';

class TelaRecuperarSenha extends ConsumerStatefulWidget {
  const TelaRecuperarSenha({this.email = '', super.key});

  /// O que a pessoa já tinha digitado para entrar.
  final String email;

  @override
  ConsumerState<TelaRecuperarSenha> createState() => _TelaRecuperarSenhaState();
}

class _TelaRecuperarSenhaState extends ConsumerState<TelaRecuperarSenha> {
  late final _email = TextEditingController(text: widget.email);
  bool _tentou = false;

  static final _formulario = formularioDaContaProvider(Formulario.senha);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    setState(() => _tentou = true);
    if (ref.read(faltaParaOutroProvider(EmailDaConta.senha)) > 0) return;
    if (pareceEmail(_email.text)) {
      await ref.read(_formulario.notifier).recuperarSenha(_email.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(_formulario);
    final falta = ref.watch(faltaParaOutroProvider(EmailDaConta.senha));
    final textos = Theme.of(context).textTheme;
    return Pagina(
      titulo: tr('Reset password', 'Recuperar a senha'),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Espacos.md),
              child: ListenableBuilder(
                listenable: _email,
                builder: (context, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Espacos.sm,
                  children: [
                    const SobreADemonstracao(),
                    Text(
                      tr(
                        'We will email you a link to choose a new password.',
                        'Enviaremos um e-mail com um link para escolher outra '
                            'senha.',
                      ),
                      style: textos.bodyMedium,
                    ),
                    CampoEmail(
                      controle: _email,
                      enviando: estado.enviando,
                      erro: _tentou && !pareceEmail(_email.text)
                          ? const FalhaConta(MotivoSemConta.emailInvalido)
                                .mensagem
                          : null,
                      aoConfirmar: _enviar,
                    ),
                    FilledButton(
                      onPressed: estado.enviando || falta > 0 ? null : _enviar,
                      child: Text(
                        estado.enviando
                            ? tr('Sending…', 'Enviando…')
                            : falta > 0
                            ? tr(
                                'Send again in $falta s',
                                'Enviar de novo em $falta s',
                              )
                            : tr('Send link', 'Enviar link'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (estado.enviado)
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Text(
                          // A mesma frase com ou sem conta
                          tr(
                            "If this email has an account, the link is on its way. Check the spam folder too. Links expire: if yours doesn't work, ask for another here.",
                            'Se este e-mail tiver uma conta, o link está a '
                                'caminho. Veja também a caixa de spam. O link '
                                'vence: se o seu não funcionar, peça outro '
                                'aqui.',
                          ),
                          style: textos.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          RecadoErro(estado.falha?.mensagem),
        ],
      ),
    );
  }
}
