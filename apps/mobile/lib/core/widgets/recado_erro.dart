import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

/// Diz o que não deu certo, também ao leitor de tela. Numa tela que rola, fica
/// fora da parte que rola, para aparecer sempre. Sem [texto], não ocupa espaço.
class RecadoErro extends StatelessWidget {
  const RecadoErro(this.texto, {super.key});

  final String? texto;

  @override
  Widget build(BuildContext context) => switch (texto) {
    null => const SizedBox.shrink(),
    final texto => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Espacos.md,
        vertical: Espacos.sm,
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
      ),
    ),
  };
}
