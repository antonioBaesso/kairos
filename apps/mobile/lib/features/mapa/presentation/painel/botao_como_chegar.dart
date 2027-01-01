import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/como_chegar.dart';
import '../../domain/ponto_interesse.dart';
import 'acao_extra.dart';

/// Abre a rota no app de mapas. Abaixo dele fica a ação de outra parte do app.
class BotaoComoChegar extends ConsumerWidget {
  const BotaoComoChegar(
    this.lugar, {
    required this.ficticio,
    required this.aprende,
    super.key,
  });

  final PontoInteresse lugar;
  final bool ficticio;
  final bool aprende;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falha = ref.watch(comoChegarProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.md,
        Espacos.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (falha != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Espacos.xs),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  falha.mensagem,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => ref
                  .read(comoChegarProvider.notifier)
                  .abrir(lugar, aprende: aprende),
              child: Text(tr('Directions', 'Como chegar')),
            ),
          ),
          ?ref.watch(acaoExtraProvider)?.call(lugar, ficticio: ficticio),
        ],
      ),
    );
  }
}
