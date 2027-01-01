import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../application/esperas.dart';
import '../application/formulario_da_conta.dart';

/// Pede outro e-mail de confirmação e diz quanto falta para poder repetir.
class ReenviarConfirmacao extends ConsumerWidget {
  const ReenviarConfirmacao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formulario = formularioDaContaProvider(Formulario.confirmacao);
    final estado = ref.watch(formulario);
    final falta = ref.watch(faltaParaOutroProvider(EmailDaConta.confirmacao));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Espacos.xs,
      children: [
        OutlinedButton(
          onPressed: estado.enviando || falta > 0
              ? null
              : ref.read(formulario.notifier).reenviarConfirmacao,
          child: Text(
            estado.enviando
                ? tr('Sending…', 'Enviando…')
                : falta > 0
                ? tr('Send again in $falta s', 'Enviar de novo em $falta s')
                : tr('Send the link again', 'Enviar o link de novo'),
            textAlign: TextAlign.center,
          ),
        ),
        if ((estado.falha?.mensagem ??
                (estado.enviado
                    ? tr(
                        'Sent. Check your inbox and the spam folder.',
                        'Enviado. Veja a caixa de entrada e a de spam.',
                      )
                    : null))
            case final recado?)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(recado, style: Theme.of(context).textTheme.bodyMedium),
          ),
      ],
    );
  }
}

/// Fica na tela da conta até o e-mail ser confirmado.
class AvisoDeConfirmacao extends StatefulWidget {
  const AvisoDeConfirmacao({required this.aoConferir, super.key});

  /// Pergunta ao provedor se a pessoa já abriu o link.
  final Future<Falha?> Function() aoConferir;

  @override
  State<AvisoDeConfirmacao> createState() => _AvisoDeConfirmacaoState();
}

class _AvisoDeConfirmacaoState extends State<AvisoDeConfirmacao> {
  bool _conferindo = false;
  String? _recado;

  Future<void> _conferir() async {
    setState(() {
      _conferindo = true;
      _recado = null;
    });
    final falha = await widget.aoConferir();
    // Confirmado, este aviso já saiu da tela
    if (!mounted) return;
    setState(() {
      _conferindo = false;
      _recado =
          falha?.mensagem ??
          tr(
            "It isn't verified yet. Open the link in the email and try again.",
            'Ainda não consta como confirmado. Abra o link do e-mail e tente '
                'de novo.',
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Espacos.sm,
      children: [
        Text(
          tr(
            "Your email isn't verified yet. Open the link we sent you. Until then you can read comments, but not write them. Links expire: if yours doesn't work, ask for another.",
            'O seu e-mail ainda não foi confirmado. Abra o link que enviamos. '
                'Até lá, você lê os comentários, mas não escreve. O link vence: '
                'se o seu não funcionar, peça outro.',
          ),
          style: texto,
        ),
        FilledButton(
          onPressed: _conferindo ? null : _conferir,
          child: Text(
            tr("I've opened the link", 'Já abri o link'),
            textAlign: TextAlign.center,
          ),
        ),
        if (_recado case final recado?)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(recado, style: texto),
          ),
        const ReenviarConfirmacao(),
      ],
    );
  }
}
