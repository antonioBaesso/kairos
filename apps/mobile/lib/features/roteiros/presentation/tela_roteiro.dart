import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_roteiros.dart';
import '../domain/calcular.dart';
import '../domain/roteiro_agendado.dart';
import 'agendar.dart';
import 'com_roteiros.dart';
import 'enviar.dart';
import '../domain/textos_roteiro.dart';

/// Mostra os detalhes do lugar.
typedef AbrirLugar = void Function(
  BuildContext context,
  PontoInteresse lugar, {
  required bool ficticio,
});

/// Diz se o aparelho vai avisar do roteiro. Ligado em `app/`.
final avisoNoRoteiroProvider = Provider<Widget Function(RoteiroAgendado)?>(
  (ref) => null,
);

class TelaRoteiro extends StatelessWidget {
  const TelaRoteiro(this.id, {required this.abrir, super.key});

  final String id;
  final AbrirLugar abrir;

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Itinerary', 'Roteiro'),
    child: ComRoteiros(
      construir: (roteiros) => switch (roteiros.firstWhereOrNull(
        (r) => r.id == id,
      )) {
        null => Aviso(
          icone: Icons.event_busy_outlined,
          titulo: tr('Itinerary not found', 'Roteiro não encontrado'),
          texto: tr('It may have been deleted.', 'Ele pode ter sido apagado.'),
        ),
        final r => _Detalhes(r, abrir),
      },
    ),
  );
}

class _Detalhes extends ConsumerStatefulWidget {
  const _Detalhes(this.roteiro, this.abrir);

  final RoteiroAgendado roteiro;
  final AbrirLugar abrir;

  @override
  ConsumerState<_Detalhes> createState() => _DetalhesState();
}

class _DetalhesState extends ConsumerState<_Detalhes> {
  Falha? _falha;
  bool _calculando = false;

  MeusRoteiros get _roteiros => ref.read(meusRoteirosProvider.notifier);

  void _mostrar(Result<Object?> resultado) => setState(
    () => _falha = switch (resultado) {
      Ok() => null,
      Erro(:final falha) => falha,
    },
  );

  /// Mesmo dia e hora, com os horários de agora.
  Future<void> _replanejar({bool semFavorito = false}) async {
    setState(() => _calculando = true);
    final r = widget.roteiro;
    final hora = horaLocal(r.inicio, r.fusoMinutos);
    final refez = await _roteiros.reagendar(r.id, (
      dia: r.dia,
      hora: hora.hour,
      minuto: hora.minute,
    ), semFavorito: semFavorito);
    if (!mounted) return;
    _calculando = false;
    _mostrar(refez);
  }

  Future<void> _apagar() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(tr('Delete this itinerary?', 'Apagar este roteiro?')),
        content: Text(
          [
            tr(
              'It will be deleted from this device.',
              'Ele será apagado deste aparelho.',
            ),
            if (widget.roteiro.enviados.isNotEmpty)
              tr(
                'What you saved in your calendar stays there.',
                'O que você salvou no calendário continua lá.',
              ),
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete', 'Apagar')),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    final navegador = Navigator.of(context);
    final apagou = await _roteiros.apagar(widget.roteiro.id);
    if (!mounted) return;
    apagou is Ok ? navegador.pop() : _mostrar(apagou);
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final r = widget.roteiro;
    final permitido = r.permitidoPor(
      ref.watch(contextoRoteirosProvider).filtro,
    );
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    final lista = ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SeloDemonstracao(dadosFicticios: r.ficticio),
        ),
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(
              tituloDoRoteiro(r, permitido: permitido),
              style: textos.headlineMedium,
            ),
          ),
        ),
        const SizedBox(height: Espacos.xs),
        Text(quandoAcontece(r), style: textos.titleMedium),
        if (permitido) ?ref.watch(avisoNoRoteiroProvider)?.call(r),
        const SizedBox(height: Espacos.xs),
        if (permitido)
          ..._paradas(r, secundario)
        else
          Text(
            tr(
              'It has a place you chose to hide. Recalculate to swap it for another one.',
              'Ele tem um lugar que você escolheu esconder. Recalcule para '
                  'trocá-lo por outro.',
            ),
            style: textos.bodyMedium,
          ),
        const SizedBox(height: Espacos.lg),
        FilledButton(
          onPressed: _calculando
              ? null
              : () => abrirReagendamento(context, ref, r),
          child: Text(tr('Reschedule', 'Reagendar')),
        ),
        if (permitido && r.futuroEm(ref.watch(agoraProvider)))
          TextButton(
            onPressed: _calculando ? null : () => abrirEnvio(context, r),
            child: Text(
              tr('Send to calendar', 'Enviar ao calendário'),
              textAlign: TextAlign.center,
            ),
          ),
        if (_falha is SemFavoritoNoDia)
          TextButton(
            onPressed: _calculando
                ? null
                : () => _replanejar(semFavorito: true),
            child: Text(
              tr('Continue without favorites', 'Seguir sem favoritos'),
              textAlign: TextAlign.center,
            ),
          ),
        TextButton(
          onPressed: _calculando ? null : _replanejar,
          child: Text(
            _calculando
                ? tr('Checking opening hours…', 'Conferindo os horários…')
                : tr('Recalculate', 'Recalcular'),
          ),
        ),
        TextButton(
          onPressed: _calculando ? null : _apagar,
          child: Text(tr('Delete itinerary', 'Apagar roteiro')),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: lista),
        RecadoErro(_falha?.mensagem),
      ],
    );
  }

  List<Widget> _paradas(RoteiroAgendado r, TextStyle? secundario) {
    final calculado = horaLocal(r.calculadoEm, r.fusoMinutos);
    return [
      Text(switch (r.partida) {
        null => tr(
          'Starts at the first stop. How you get there is up to you.',
          'Começa na primeira parada. O caminho até ela é com você.',
        ),
        final c => tr(
          'Starting point: ${c.nomeCompleto}',
          'Ponto de partida: ${c.nomeCompleto}',
        ),
      }, style: secundario),
      Text(
        tr(
          'Calculated on ${diaEscrito(diaDe(calculado))}. Opening hours may have changed since: recalculate to check. Times are estimates.',
          'Calculado em ${diaEscrito(diaDe(calculado))}. Os horários podem ter '
              'mudado desde então: recalcule para conferir. Os tempos são '
              'estimados.',
        ),
        style: secundario,
      ),
      if (r.retiradas > 0)
        Padding(
          padding: const EdgeInsets.only(top: Espacos.xs),
          child: Text(
            r.retiradas == 1
                ? tr(
                    'One stop was left out: nothing suitable is open at that time.',
                    'Uma parada saiu: nada que sirva estará aberto nesse '
                        'horário.',
                  )
                : tr(
                    '${r.retiradas} stops were left out: nothing suitable is open at that time.',
                    '${r.retiradas} paradas saíram: nada que sirva estará '
                        'aberto nesse horário.',
                  ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      for (final (i, p) in r.paradas.indexed) ...[
        const SizedBox(height: Espacos.md),
        Semantics(
          container: true,
          child: Text(
            _detalhe(p, primeira: i == 0 && r.partida == null),
            style: secundario,
          ),
        ),
        const SizedBox(height: Espacos.xxs),
        LinhaToque(
          icone: Icones.pin,
          titulo: p.lugar.nome,
          detalhe: [
            tr(
              '${_hora(p.chegada, r)} to ${_hora(p.saida, r)}',
              '${_hora(p.chegada, r)} às ${_hora(p.saida, r)}',
            ),
            p.lugar.categoria.nome,
            ?p.lugar.endereco,
          ].join('\n'),
          aoTocar: () => widget.abrir(context, p.lugar, ficticio: r.ficticio),
        ),
      ],
    ];
  }

  static String _hora(DateTime instante, RoteiroAgendado r) =>
      horaEscrita(instante, r.fusoMinutos);

  static String _detalhe(ParadaAgendada p, {required bool primeira}) => [
    if (!primeira)
      p.minutos <= 1
          ? tr('Right next door', 'Ao lado')
          : tr(
              'About ${p.minutos} min to get there',
              'Cerca de ${p.minutos} min até lá',
            ),
    if (p.lugar.horario == null)
      tr(
        'Opening hours not provided, check before you go',
        'Horário não informado, confira antes de ir',
      )
    else
      tr('Open at that time', 'Aberto nesse horário'),
    if (p.trocada)
      tr(
        'Replaces a stop that did not fit',
        'No lugar de outra que não servia',
      ),
  ].join(' · ');
}
