import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/escolher_quando.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_roteiros.dart';
import '../domain/calcular.dart';
import '../domain/roteiro_agendado.dart';

/// Chamado depois de um roteiro ser marcado. Ligado em `app/`.
final aoAgendarProvider = Provider<Future<void> Function()>(
  (ref) => () async {},
);

/// Aparece na conversa, embaixo de um roteiro.
class BotaoAgendar extends ConsumerWidget {
  const BotaoAgendar(this.roteiro, {super.key});

  final RoteiroSugerido roteiro;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(top: Espacos.sm),
    child: FilledButton(
      onPressed: () async {
        final id = await _abrir(
          context,
          titulo: tr('Schedule itinerary', 'Agendar roteiro'),
          inicio: roteiro.visitas.first.chegada,
          fusoMinutos: fusoDe(roteiro.visitas.map((v) => v.lugar)),
          marcar: (quando, desistiu, {required semFavorito}) => ref
              .read(meusRoteirosProvider.notifier)
              .agendar(
                roteiro,
                quando,
                desistiu: desistiu,
                semFavorito: semFavorito,
              ),
        );
        if (id == null || !context.mounted) return;
        // O roteiro abre por trás do pedido de permissão
        final pedido = ref.read(aoAgendarProvider);
        unawaited(context.push<void>(Caminhos.roteiro(id)));
        await pedido();
      },
      child: Text(
        tr('Schedule for another day', 'Agendar para outro dia'),
        textAlign: TextAlign.center,
      ),
    ),
  );
}

Future<void> abrirReagendamento(
  BuildContext context,
  WidgetRef ref,
  RoteiroAgendado roteiro,
) => _abrir(
  context,
  titulo: tr('Reschedule itinerary', 'Reagendar roteiro'),
  inicio: roteiro.inicio,
  fusoMinutos: roteiro.fusoMinutos,
  dia: roteiro.dia,
  marcar: (quando, desistiu, {required semFavorito}) => ref
      .read(meusRoteirosProvider.notifier)
      .reagendar(
        roteiro.id,
        quando,
        desistiu: desistiu,
        semFavorito: semFavorito,
      ),
);

typedef _Marcar = Future<Result<RoteiroAgendado>> Function(
  DiaEHora quando,
  bool Function() desistiu, {
  required bool semFavorito,
});

/// Devolve o id do roteiro marcado. Nulo se a pessoa desistir.
Future<String?> _abrir(
  BuildContext context, {
  required String titulo,
  required DateTime inicio,
  required int? fusoMinutos,
  required _Marcar marcar,
  Dia? dia,
}) async {
  String? id;
  await abrirFolha(
    context,
    nome: titulo,
    mostrarNome: true,
    child: _Quando(
      titulo: titulo,
      inicio: inicio,
      fusoMinutos: fusoMinutos,
      dia: dia,
      marcar: marcar,
      aoMarcar: (r) => id = r.id,
    ),
  );
  return id;
}

/// Dia e hora. Só fecha depois de o roteiro ser calculado e guardado.
class _Quando extends ConsumerStatefulWidget {
  const _Quando({
    required this.titulo,
    required this.inicio,
    required this.fusoMinutos,
    required this.dia,
    required this.marcar,
    required this.aoMarcar,
  });

  final String titulo;
  final DateTime inicio;
  final int? fusoMinutos;
  final Dia? dia;
  final _Marcar marcar;
  final ValueChanged<RoteiroAgendado> aoMarcar;

  @override
  ConsumerState<_Quando> createState() => _QuandoState();
}

class _QuandoState extends ConsumerState<_Quando> {
  late Dia? _dia = widget.dia;
  late TimeOfDay _hora = TimeOfDay.fromDateTime(
    horaLocal(widget.inicio, widget.fusoMinutos),
  );
  Falha? _falha;
  bool _calculando = false;

  Future<void> _escolherDia() async {
    final hoje = diaDe(
      horaLocal(ref.read(relogioProvider).agora(), widget.fusoMinutos),
    );
    final ultimo = somarDias(hoje, RoteiroAgendado.maximoDeDias);
    final atual = _dia;
    final escolhido = await escolherDia(
      context,
      titulo: tr('Day', 'Dia'),
      inicial: atual != null && compararDias(atual, hoje) >= 0
          ? atual
          : somarDias(hoje, 1),
      primeiro: hoje,
      ultimo: ultimo,
    );
    if (escolhido == null || !mounted) return;
    setState(() {
      _dia = escolhido;
      _falha = null;
    });
  }

  Future<void> _escolherHora() async {
    final escolhida = await escolherHora(
      context,
      titulo: tr('Start time', 'Hora de começar'),
      inicial: _hora,
    );
    if (escolhida == null || !mounted) return;
    setState(() {
      _hora = escolhida;
      _falha = null;
    });
  }

  Future<void> _marcar({bool semFavorito = false}) async {
    final dia = _dia;
    if (dia == null) {
      setState(
        () => _falha = FalhaRoteiro(tr('Choose the day.', 'Escolha o dia.')),
      );
      return;
    }
    setState(() {
      _falha = null;
      _calculando = true;
    });
    final marcou = await widget.marcar(
      (
        dia: dia,
        hora: _hora.hour,
        minuto: _hora.minute,
        // Fechar a folha no meio do cálculo é desistir
      ),
      () => !mounted,
      semFavorito: semFavorito,
    );
    if (!mounted) return;
    switch (marcou) {
      case Ok(:final valor):
        widget.aoMarcar(valor);
        Navigator.pop(context);
      case Erro(:final falha):
        setState(() {
          _falha = falha;
          _calculando = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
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
            Text(
              tr(
                'Kairos checks the opening hours for that day and swaps what will be closed.',
                'O Kairos confere os horários desse dia e troca o que estiver '
                    'fechado.',
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: Espacos.sm),
            LinhaToque(
              naFolha: true,
              icone: Icones.relogio,
              titulo: tr('Day', 'Dia'),
              detalhe: switch (_dia) {
                null => tr('Choose a date', 'Escolher data'),
                final d => diaEscrito(d),
              },
              aoTocar: _escolherDia,
            ),
            const SizedBox(height: Espacos.xs),
            LinhaToque(
              naFolha: true,
              icone: Icones.relogio,
              titulo: tr('Start time', 'Hora de começar'),
              detalhe: minutosEscritos(_hora.hour * 60 + _hora.minute),
              aoTocar: _escolherHora,
            ),
            const SizedBox(height: Espacos.md),
            FilledButton(
              onPressed: _calculando ? null : _marcar,
              child: Text(
                _calculando
                    ? tr('Checking opening hours…', 'Conferindo os horários…')
                    : widget.titulo,
                textAlign: TextAlign.center,
              ),
            ),
            if (_falha is SemFavoritoNoDia)
              TextButton(
                onPressed: () => _marcar(semFavorito: true),
                child: Text(
                  tr('Continue without favorites', 'Seguir sem favoritos'),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
      RecadoErro(_falha?.mensagem),
    ],
  );
}
