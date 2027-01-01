import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/enviar_ao_calendario.dart';
import '../application/meus_roteiros.dart';
import '../domain/roteiro_agendado.dart';

Future<void> abrirEnvio(BuildContext context, RoteiroAgendado roteiro) =>
    abrirFolha(
      context,
      nome: tr('Send to calendar', 'Enviar ao calendário'),
      mostrarNome: true,
      child: _Envio(roteiro),
    );

/// Uma linha por parada: o sistema abre um evento de cada vez.
class _Envio extends ConsumerWidget {
  const _Envio(this.inicial);

  final RoteiroAgendado inicial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = switch (ref.watch(meusRoteirosProvider)) {
      final RoteirosProntos s => s.comId(inicial.id) ?? inicial,
      _ => inicial,
    };
    final textos = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              Espacos.md,
              Espacos.xs,
              Espacos.md,
              Espacos.md,
            ),
            children: [
              if (r.ficticio) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: SeloDemonstracao(dadosFicticios: true),
                ),
                const SizedBox(height: Espacos.xs),
              ],
              if (r.mudouDepoisDoEnvio) ...[
                Text(
                  tr(
                    'This itinerary changed after you sent it. The old events may still be in your calendar: check and delete them there.',
                    'Este roteiro mudou depois do envio. Os eventos antigos '
                        'podem continuar no seu calendário: confira e '
                        'apague-os por lá.',
                  ),
                  style: textos.titleMedium,
                ),
                const SizedBox(height: Espacos.sm),
              ],
              Text(
                tr(
                  'Tap a stop to open it in your calendar and save it there. Later changes in Kairos are not sent.',
                  'Toque em uma parada para abri-la no seu calendário e salvar '
                      'por lá. O que mudar depois no Kairos não é enviado.',
                ),
                style: textos.bodyMedium,
              ),
              for (final p in r.paradas)
                Padding(
                  padding: const EdgeInsets.only(top: Espacos.sm),
                  child: LinhaToque(
                    naFolha: true,
                    icone: Icones.relogio,
                    titulo: p.lugar.nome,
                    detalhe: [
                      _horas(p, r.fusoMinutos),
                      if (r.enviada(p))
                        tr('Sent to calendar', 'Enviado ao calendário'),
                    ].join('\n'),
                    aoTocar: () => _enviar(context, ref, r, p),
                  ),
                ),
            ],
          ),
        ),
        RecadoErro(ref.watch(enviarAoCalendarioProvider)?.mensagem),
      ],
    );
  }

  static String _horas(ParadaAgendada p, int? fuso) {
    final (de, ate) = (
      horaEscrita(p.chegada, fuso),
      horaEscrita(p.saida, fuso),
    );
    return tr('$de to $ate', '$de às $ate');
  }

  static Future<void> _enviar(
    BuildContext context,
    WidgetRef ref,
    RoteiroAgendado r,
    ParadaAgendada p,
  ) async {
    if (r.enviada(p) && !await _querRepetir(context)) return;
    if (!context.mounted) return;
    await ref.read(enviarAoCalendarioProvider.notifier).enviar(r, p);
  }

  static Future<bool> _querRepetir(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(tr('Send again?', 'Enviar de novo?')),
          content: Text(
            tr(
              'You already sent this stop. Your calendar may end up with two events.',
              'Você já enviou esta parada. O calendário pode ficar com dois '
                  'eventos iguais.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Cancel', 'Cancelar')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Send again', 'Enviar de novo')),
            ),
          ],
        ),
      ) ??
      false;
}
