import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/credito_da_foto.dart';
import '../../domain/ponto_interesse.dart';

/// Autor e licença da foto. O toque abre a página em que ela foi publicada.
class LinhaCreditoFoto extends ConsumerWidget {
  const LinhaCreditoFoto(this.credito, {super.key});

  final CreditoFoto credito;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final falha = ref.watch(creditoDaFotoProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: cores.textoSecundario,
            padding: EdgeInsets.zero,
            minimumSize: const Size(alvoDeToque, alvoDeToque),
            alignment: Alignment.centerLeft,
            textStyle: textos.labelSmall,
          ),
          onPressed: () =>
              ref.read(creditoDaFotoProvider.notifier).abrir(credito.pagina),
          child: Text(
            [
              'Foto: ${credito.autor ?? 'autor não informado'}',
              credito.licenca,
              'Wikimedia Commons',
            ].join(' · '),
          ),
        ),
        if (falha != null)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(falha.mensagem, style: textos.bodyMedium),
          ),
      ],
    );
  }
}
