import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_roteiros.dart';
import '../domain/roteiro_agendado.dart';

/// Mostra carregando ou erro até haver roteiros para [construir].
class ComRoteiros extends ConsumerWidget {
  const ComRoteiros({required this.construir, super.key});

  final Widget Function(List<RoteiroAgendado> roteiros) construir;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    meusRoteirosProvider,
  )) {
    RoteirosCarregando() => Center(
      child: CircularProgressIndicator(
        semanticsLabel: tr('Opening your itineraries', 'Abrindo seus roteiros'),
      ),
    ),
    RoteirosProntos() => construir(
      ref.watch(roteirosVisiveisProvider) ?? const [],
    ),
    RoteirosIndisponiveis(:final falha) => Aviso(
      anunciar: true,
      icone: Icons.error_outline,
      titulo: tr('Something went wrong', 'Algo deu errado'),
      texto: falha.mensagem,
      acao: FilledButton(
        onPressed: ref.read(meusRoteirosProvider.notifier).tentarDeNovo,
        child: Text(tr('Try again', 'Tentar de novo')),
      ),
    ),
  };
}
