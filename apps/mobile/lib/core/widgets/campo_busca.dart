import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

/// Campo de busca do app, com lupa e botão de limpar.
class CampoBusca extends StatelessWidget {
  const CampoBusca({
    required this.controle,
    required this.rotulo,
    required this.aoDigitar,
    this.foco,
    this.aoConfirmar,
    this.aoLimpar,
    super.key,
  });

  final TextEditingController controle;
  final String rotulo;
  final ValueChanged<String> aoDigitar;
  final FocusNode? foco;
  final ValueChanged<String>? aoConfirmar;

  /// Sem isto, limpar equivale a apagar o texto.
  final VoidCallback? aoLimpar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    OutlineInputBorder borda(Color cor, [double largura = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(Cantos.campo),
          borderSide: BorderSide(color: cor, width: largura),
        );
    return ListenableBuilder(
      listenable: controle,
      builder: (context, _) => TextField(
        controller: controle,
        focusNode: foco,
        onChanged: aoDigitar,
        onSubmitted: aoConfirmar,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          label: Text(rotulo),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          filled: true,
          fillColor: cores.painelItem,
          prefixIcon: Padding(
            padding: const EdgeInsets.all(Espacos.sm),
            child: Icone(Icones.busca, cor: cores.acao),
          ),
          suffixIcon: controle.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    controle.clear();
                    aoLimpar == null ? aoDigitar('') : aoLimpar!();
                  },
                ),
          enabledBorder: borda(cores.acao.withValues(alpha: 0.4)),
          focusedBorder: borda(cores.acao, 2),
        ),
      ),
    );
  }
}
