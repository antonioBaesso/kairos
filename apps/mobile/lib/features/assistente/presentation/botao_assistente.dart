import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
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
      tooltip: 'Perguntar ao assistente',
      style: IconButton.styleFrom(
        backgroundColor: cores.acao,
        fixedSize: const Size.square(Tamanhos.botaoFlutuante),
        elevation: 4,
        shadowColor: cores.texto,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cantos.campo),
        ),
      ),
      icon: Icone(Icones.brilho, cor: cores.sobreAcao, tamanho: 24),
      onPressed: () => context.push(Caminhos.assistente),
    );
  }
}
