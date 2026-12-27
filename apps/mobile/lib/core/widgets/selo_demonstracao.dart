import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../configuracao.dart';
import '../tema/cores_app.dart';
import '../tema/medidas.dart';

/// Avisa que os dados da tela são de exemplo. Some fora da demonstração.
class SeloDemonstracao extends ConsumerWidget {
  const SeloDemonstracao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(configuracaoProvider).demo) return const SizedBox.shrink();
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cores.selo,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espacos.sm,
          vertical: Espacos.xxs,
        ),
        child: Text(
          'Demonstração',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: cores.sobreSelo),
        ),
      ),
    );
  }
}
