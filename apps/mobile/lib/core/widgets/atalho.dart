import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

/// Botão em forma de pílula, para uma escolha de um toque.
class Atalho extends StatelessWidget {
  const Atalho({
    required this.icone,
    required this.texto,
    required this.aoTocar,
    this.ativo = false,
    super.key,
  });

  /// Recebe a cor do texto. Dá lugar a um visto quando [ativo].
  final Widget Function(Color cor) icone;
  final String texto;
  final bool ativo;

  /// Nulo quando não dá para tocar agora.
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final frente = ativo ? cores.sobreAcao : cores.acao;
    return MergeSemantics(
      child: Semantics(
        selected: ativo,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            backgroundColor: ativo ? cores.acao : cores.painelCartao,
            foregroundColor: frente,
            minimumSize: const Size(alvoDeToque, alvoDeToque),
            padding: const EdgeInsets.symmetric(horizontal: Espacos.md),
            shape: const StadiumBorder(),
          ),
          icon: ativo
              ? Icon(Icons.check, color: frente, size: Tamanhos.iconePequeno)
              : icone(frente),
          label: Text(texto),
          onPressed: aoTocar,
        ),
      ),
    );
  }
}
