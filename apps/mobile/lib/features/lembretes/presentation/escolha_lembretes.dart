import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/linha_escolha.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/lembretes.dart';
import '../domain/lembrete.dart';

/// Nas configurações: liga e desliga os avisos dos roteiros.
class EscolhaLembretes extends ConsumerStatefulWidget {
  const EscolhaLembretes({super.key});

  @override
  ConsumerState<EscolhaLembretes> createState() => _EscolhaLembretesState();
}

class _EscolhaLembretesState extends ConsumerState<EscolhaLembretes> {
  Falha? _falha;

  Future<void> _mudar(bool ligar) async {
    final mudou = await ref
        .read(lembretesProvider.notifier)
        .mudar(ligar: ligar);
    if (!mounted) return;
    setState(
      () => _falha = switch (mudou) {
        Ok() => null,
        Erro(:final falha) => falha,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(lembretesProvider);
    final avisa = estado != null && estado.ligados && estado.permitido;
    final falha = switch (_falha) {
      // A pessoa deu a permissão nos ajustes do aparelho
      SemPermissao() when estado?.permitido ?? false => null,
      final f => f,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinhaEscolha(
          titulo: tr('Itinerary reminders', 'Lembretes dos roteiros'),
          detalhe: tr(
            'A notification a day and two hours before. The phone may delay it a little.',
            'Uma notificação um dia e duas horas antes. O aparelho pode '
                'atrasá-la um pouco.',
          ),
          ligada: avisa,
          aoMudar: estado == null ? null : _mudar,
        ),
        RecadoErro(falha?.mensagem),
        if (falha is SemPermissao)
          TextButton(
            onPressed: ref.read(notificadorProvider).abrirAjustes,
            child: Text(
              tr('Open phone settings', 'Abrir ajustes do aparelho'),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
