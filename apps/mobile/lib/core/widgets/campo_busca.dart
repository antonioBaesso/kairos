import 'package:kairos/core/idioma.dart';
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
    this.fim,
    this.voz,
    super.key,
  });

  final TextEditingController controle;
  final String rotulo;
  final ValueChanged<String> aoDigitar;

  /// Com ele, tocar fora do campo fecha o teclado.
  final FocusNode? foco;
  final ValueChanged<String>? aoConfirmar;

  /// Fica no fim do campo enquanto não há o que limpar. A lupa, que só enfeita,
  /// dá o espaço dela.
  final Widget? fim;

  /// O microfone. Fica sempre à vista, com ou sem texto.
  final Widget? voz;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    OutlineInputBorder borda(Color cor, [double largura = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(Cantos.campo),
          borderSide: BorderSide(color: cor, width: largura),
        );
    // Com o microfone, a dica em letra grande precisa do espaço da lupa
    final textoGrande = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return ListenableBuilder(
      listenable: controle,
      builder: (context, _) => Semantics(
        label: rotulo,
        child: TextField(
          controller: controle,
          focusNode: foco,
          onChanged: aoDigitar,
          onSubmitted: aoConfirmar,
          onTapOutside: (_) => foco?.unfocus(),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hint: ExcludeSemantics(
              child: Text(
                rotulo,
                // Escondida pelo que foi digitado, ela ainda ocupa espaço
                maxLines: controle.text.isEmpty ? null : 1,
              ),
            ),
            filled: true,
            fillColor: cores.painelItem,
            prefixIcon:
                controle.text.isEmpty &&
                    (fim != null || voz != null && textoGrande)
                ? null
                : Padding(
                    padding: const EdgeInsets.all(Espacos.sm),
                    child: Icone(Icones.busca, cor: cores.acao),
                  ),
            suffixIcon: _acoes(
              controle.text.isEmpty
                  ? fim
                  : IconButton(
                      tooltip: tr('Clear search', 'Limpar busca'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(alvoDeToque),
                      ),
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        controle.clear();
                        aoDigitar('');
                      },
                    ),
            ),
            enabledBorder: borda(cores.acao.withValues(alpha: 0.4)),
            focusedBorder: borda(cores.acao, 2),
          ),
        ),
      ),
    );
  }

  /// O microfone fica sempre no mesmo lugar da árvore: se mudasse enquanto a
  /// pessoa fala, o texto não teria para onde voltar.
  Widget? _acoes(Widget? ultima) => voz == null
      ? ultima
      : Row(mainAxisSize: MainAxisSize.min, children: [voz!, ?ultima]);
}
