import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_roteiros.dart';
import '../domain/roteiro_agendado.dart';
import 'calendario.dart';
import 'com_roteiros.dart';
import '../domain/textos_roteiro.dart';

/// Calendário do app, com os roteiros de cada dia.
class TelaRoteiros extends StatelessWidget {
  const TelaRoteiros({super.key});

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('My itineraries', 'Meus roteiros'),
    child: ComRoteiros(construir: _Agenda.new),
  );
}

class _Agenda extends ConsumerStatefulWidget {
  const _Agenda(this.roteiros);

  final List<RoteiroAgendado> roteiros;

  @override
  ConsumerState<_Agenda> createState() => _AgendaState();
}

class _AgendaState extends ConsumerState<_Agenda> {
  /// O primeiro dia do mês à vista.
  late Dia _mes = (ano: _hoje.ano, mes: _hoje.mes, dia: 1);

  /// Sem um dia escolhido, a lista traz os próximos.
  Dia? _dia;

  Dia get _hoje => diaDe(ref.read(relogioProvider).agora().toLocal());

  void _mudarMes(int passo) => setState(() {
    _mes = diaDe(DateTime.utc(_mes.ano, _mes.mes + passo));
    _dia = null;
  });

  @override
  Widget build(BuildContext context) {
    final agora = ref.watch(agoraProvider);
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final porDia = groupBy(widget.roteiros, (r) => r.dia);
    final dia = _dia;
    final lista = dia == null
        ? [
            for (final r in widget.roteiros)
              if (r.fim.isAfter(agora)) r,
          ]
        : porDia[dia] ?? const <RoteiroAgendado>[];
    final filtro = ref.watch(contextoRoteirosProvider).filtro;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.xs,
        Espacos.xs,
        Espacos.xs,
        Espacos.md,
      ),
      children: [
        Calendario(
          ano: _mes.ano,
          mes: _mes.mes,
          hoje: diaDe(agora.toLocal()),
          escolhido: dia,
          marcados: {
            for (final MapEntry(:key, :value) in porDia.entries)
              key: value.length,
          },
          aoEscolher: (d) => setState(() => _dia = d == _dia ? null : d),
          aoMudarMes: _mudarMes,
        ),
        const SizedBox(height: Espacos.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Espacos.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: Espacos.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    liveRegion: true,
                    child: Text(
                      dia == null
                          ? tr('Coming up', 'Próximos')
                          : diaEscrito(dia),
                      style: textos.titleLarge,
                    ),
                  ),
                  if (lista.isNotEmpty)
                    SeloDemonstracao(
                      dadosFicticios: lista.any((r) => r.ficticio),
                    ),
                ],
              ),
              const SizedBox(height: Espacos.xs),
              if (lista.isEmpty)
                Text(
                  dia == null
                      ? tr(
                          'Nothing scheduled yet. Ask the assistant for an itinerary and tap "Schedule for another day".',
                          'Nada marcado ainda. Peça um roteiro ao assistente '
                              'e toque em "Agendar para outro dia".',
                        )
                      : tr(
                          'Nothing scheduled for this day.',
                          'Nada marcado neste dia.',
                        ),
                  style: textos.bodyMedium?.copyWith(
                    color: cores.textoSecundario,
                  ),
                ),
              for (final r in lista)
                Padding(
                  padding: const EdgeInsets.only(bottom: Espacos.xs),
                  child: LinhaToque(
                    icone: Icones.relogio,
                    titulo: tituloDoRoteiro(
                      r,
                      permitido: r.permitidoPor(filtro),
                    ),
                    detalhe:
                        '${quandoAcontece(r)}\n'
                        '${quantasParadas(r.paradas.length)}',
                    aoTocar: () => context.push(Caminhos.roteiro(r.id)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
