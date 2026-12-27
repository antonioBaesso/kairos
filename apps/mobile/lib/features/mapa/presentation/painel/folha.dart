import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/movimento.dart';
import 'package:material_ui/material_ui.dart';

/// Folha que sobe de baixo, com botão de fechar sempre à vista. Fundo e
/// cantos vêm do tema, para acompanhar a troca com ela aberta.
Future<void> abrirFolha(BuildContext context, Widget conteudo) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: semMovimento(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) {
        final cores = CoresApp.of(context);
        return SafeArea(
          top: false,
          child: Stack(
            children: [
              conteudo,
              Positioned(
                top: Espacos.lg,
                right: Espacos.lg,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: cores.superficie,
                    foregroundColor: cores.texto,
                    minimumSize: const Size.square(alvoDeToque),
                  ),
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        );
      },
    );
