import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/movimento.dart';
import 'package:kairos/core/widgets/teclado.dart';
import 'package:material_ui/material_ui.dart';

/// Folha que sobe de baixo, com botão de fechar. Fundo e
/// cantos vêm do tema, para acompanhar a troca com ela aberta.
///
/// [nome] é o que o leitor de tela anuncia. Com [mostrarNome], ele também
/// aparece num cabeçalho fixo; sem, o botão flutua sobre o conteúdo.
/// Completa com o que o conteúdo devolver, ou nulo se a pessoa só fechar.
Future<T?> abrirFolha<T>(
  BuildContext context, {
  required String nome,
  required Widget child,
  bool mostrarNome = false,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  sheetAnimationStyle: semMovimento(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (context) => Semantics(
    namesRoute: true,
    scopesRoute: true,
    explicitChildNodes: true,
    label: mostrarNome ? null : nome,
    child: SafeArea(
      top: false,
      child: mostrarNome
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Com pouca altura, o que a pessoa digita vem primeiro
                if (!poucaAlturaAcimaDoTeclado(context))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Espacos.md,
                      Espacos.md,
                      Espacos.md,
                      Espacos.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              nome,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ),
                        const _Fechar(),
                      ],
                    ),
                  ),
                Flexible(child: child),
              ],
            )
          : Stack(
              children: [
                child,
                const Positioned(
                  top: Espacos.lg,
                  right: Espacos.lg,
                  child: _Fechar(),
                ),
              ],
            ),
    ),
  ),
);

class _Fechar extends StatelessWidget {
  const _Fechar();

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return IconButton.filled(
      style: IconButton.styleFrom(
        backgroundColor: cores.painelItem,
        foregroundColor: cores.texto,
        minimumSize: const Size.square(alvoDeToque),
      ),
      tooltip: tr('Close', 'Fechar'),
      onPressed: () => Navigator.pop(context),
      icon: const Icon(Icons.close),
    );
  }
}
