import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

InputDecoration _decoracao(
  BuildContext context, {
  String? ajuda,
  String? erro,
  Widget? fim,
}) => InputDecoration(
  helperText: ajuda,
  helperMaxLines: 3,
  errorText: erro,
  errorMaxLines: 4,
  suffixIcon: fim,
  filled: true,
  fillColor: CoresApp.of(context).painelItem,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(Cantos.campo)),
);

/// O rótulo fica em cima: dentro do campo, a letra grande o cortaria.
class _ComRotulo extends StatelessWidget {
  const _ComRotulo(this.rotulo, {required this.child});

  final String rotulo;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Espacos.xxs,
    children: [
      ExcludeSemantics(
        child: Text(rotulo, style: Theme.of(context).textTheme.titleMedium),
      ),
      Semantics(label: rotulo, child: child),
    ],
  );
}

class CampoEmail extends StatelessWidget {
  const CampoEmail({
    required this.controle,
    required this.enviando,
    this.erro,
    this.aoConfirmar,
    super.key,
  });

  final TextEditingController controle;
  final bool enviando;
  final String? erro;

  /// Sem ele, o teclado leva ao próximo campo.
  final VoidCallback? aoConfirmar;

  @override
  Widget build(BuildContext context) => _ComRotulo(
    tr('Email', 'E-mail'),
    child: TextField(
      controller: controle,
      readOnly: enviando,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.username, AutofillHints.email],
      textInputAction: aoConfirmar == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: aoConfirmar == null ? null : (_) => aoConfirmar!(),
      decoration: _decoracao(context, erro: erro),
    ),
  );
}

/// Escondida até a pessoa pedir para ver.
class CampoSenha extends StatefulWidget {
  const CampoSenha({
    required this.controle,
    required this.enviando,
    required this.rotulo,
    this.nova = false,
    this.foco,
    this.proximo,
    this.ajuda,
    this.erro,
    this.aoConfirmar,
    super.key,
  });

  final TextEditingController controle;
  final bool enviando;
  final String rotulo;

  /// O gerenciador de senhas oferece criar uma, em vez de preencher.
  final bool nova;
  final FocusNode? foco;

  /// O "próximo" do teclado pararia no botão de mostrar a senha.
  final FocusNode? proximo;
  final String? ajuda;
  final String? erro;
  final VoidCallback? aoConfirmar;

  @override
  State<CampoSenha> createState() => _CampoSenhaState();
}

class _CampoSenhaState extends State<CampoSenha> {
  bool _visivel = false;

  @override
  Widget build(BuildContext context) => _ComRotulo(
    widget.rotulo,
    child: TextField(
      controller: widget.controle,
      focusNode: widget.foco,
      onEditingComplete: widget.proximo?.requestFocus,
      readOnly: widget.enviando,
      obscureText: !_visivel,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        widget.nova ? AutofillHints.newPassword : AutofillHints.password,
      ],
      textInputAction: widget.aoConfirmar == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: widget.aoConfirmar == null
          ? null
          : (_) => widget.aoConfirmar!(),
      decoration: _decoracao(
        context,
        ajuda: widget.ajuda,
        erro: widget.erro,
        fim: IconButton(
          tooltip: _visivel
              ? tr('Hide password', 'Esconder a senha')
              : tr('Show password', 'Mostrar a senha'),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(alvoDeToque),
          ),
          icon: Icon(
            _visivel
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          onPressed: () => setState(() => _visivel = !_visivel),
        ),
      ),
    ),
  );
}
