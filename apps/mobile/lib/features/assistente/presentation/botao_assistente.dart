import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

/// Botão flutuante do mapa que abre a conversa.
class BotaoAssistente extends StatelessWidget {
  const BotaoAssistente({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return IconButton.filled(
      tooltip: tr('Ask the assistant', 'Perguntar ao assistente'),
      style: IconButton.styleFrom(
        backgroundColor: cores.acao,
        fixedSize: const Size.square(Tamanhos.botaoFlutuante),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cantos.campo),
        ),
      ),
      icon: Icone(Icones.bolhas, cor: cores.sobreAcao, tamanho: 32),
      onPressed: () => context.push(Caminhos.assistente),
    );
  }
}
