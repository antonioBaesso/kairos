import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:material_ui/material_ui.dart';

import '../application/lembretes.dart';
import '../domain/lembrete.dart';

/// Na tela do roteiro: diz quando o aparelho vai avisar. Some quando não há
/// mais o que avisar.
class AvisoDoRoteiro extends ConsumerWidget {
  const AvisoDoRoteiro(this.roteiro, {super.key});

  final RoteiroAgendado roteiro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(lembretesProvider);
    final faltam = avisosDe(roteiro, ref.watch(agoraProvider));
    if (estado == null || faltam.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Espacos.xs),
      child: LinhaToque(
        icone: Icones.relogio,
        titulo: tr('Reminders', 'Lembretes'),
        detalhe: !estado.ligados || !estado.permitido
            ? tr('Off. Tap to turn on.', 'Desligados. Toque para ligar.')
            : faltam.contains(Antecedencia.umDia)
            ? tr('A day and two hours before', 'Um dia e duas horas antes')
            : tr('Two hours before', 'Duas horas antes'),
        aoTocar: () => context.push(Caminhos.configuracoes),
      ),
    );
  }
}
