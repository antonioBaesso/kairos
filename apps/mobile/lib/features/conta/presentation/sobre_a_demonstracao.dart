import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

/// Na demonstração, conta nenhuma é de verdade, e quem digita uma senha precisa
/// saber.
class SobreADemonstracao extends ConsumerWidget {
  const SobreADemonstracao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(configuracaoProvider).demo
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Espacos.xs,
          children: [
            const SeloDemonstracao(),
            Text(
              tr(
                "Accounts here are pretend: nothing leaves the phone, no email is sent and they vanish when the app closes. Don't use a real password.",
                'As contas daqui são de mentira: nada sai do celular, nenhum '
                    'e-mail é enviado e elas somem quando o app fecha. Não use '
                    'uma senha de verdade.',
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        )
      : const SizedBox.shrink();
}
