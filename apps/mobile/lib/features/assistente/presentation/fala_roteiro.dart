import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../domain/roteiro.dart';
import '../domain/roteiro_sugerido.dart';
import 'falas.dart';

/// Roteiro com as paradas em ordem. O toque em uma abre o painel do lugar.
class BalaoDoRoteiro extends ConsumerWidget {
  const BalaoDoRoteiro(
    this.paradas, {
    required this.pedido,
    this.favoritos,
    super.key,
  });

  final List<Parada> paradas;
  final PreferenciasRoteiro pedido;
  final bool? favoritos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final item = ref.watch(itemDoLugarProvider);
    return Balao(
      cor: cores.superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ref.watch(noMapaProvider.select((m) => m.demonstracao))) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: SeloDemonstracao(dadosFicticios: true),
            ),
            const SizedBox(height: Espacos.xs),
          ],
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(_resumo, style: textos.bodyMedium),
          ),
          for (final (i, p) in paradas.indexed) ...[
            const SizedBox(height: Espacos.md),
            CabecalhoDaParada(
              i + 1,
              p,
              detalhe: '${aPeEscrito(p.minutosAPe)} · ${horarioDaParada(p)}',
            ),
            const SizedBox(height: Espacos.xxs),
            item(p.lugar),
          ],
          if (paradas.isNotEmpty)
            ?ref
                .watch(acaoDoRoteiroProvider)
                ?.call(
                  RoteiroSugerido.dasRegras(
                    paradas,
                    pedido,
                    favoritos: favoritos,
                  ),
                ),
          const SizedBox(height: Espacos.sm),
          const FeitoPorRegras(),
        ],
      ),
    );
  }

  String get _resumo {
    if (paradas.isEmpty) {
      return tr(
        'Nothing around here fits that request. Try more time, a longer distance or other kinds of place.',
        'Nada por aqui coube nesse pedido. Tente mais tempo, uma '
            'distância maior ou outros tipos de lugar.',
      );
    }
    final (primeira, ultima) = (paradas.first, paradas.last);
    final quantas = paradas.length == 1
        ? tr('one stop', 'uma parada')
        : tr('${paradas.length} stops', '${paradas.length} paradas');
    return tr(
      'Itinerary with $quantas, from ${_hora(primeira.chegada, primeira)} to ${_hora(ultima.saida, ultima)}:',
      'Roteiro com $quantas, das ${_hora(primeira.chegada, primeira)} às '
          '${_hora(ultima.saida, ultima)}:',
    );
  }
}

String _hora(DateTime instante, Parada p) =>
    horaEscrita(instante, p.lugar.fusoMinutos);

String aPeEscrito(int minutos) => minutos <= 1
    ? tr('Right next door', 'Ao lado')
    : tr('About $minutos min on foot', 'Cerca de $minutos min a pé');

String horarioDaParada(Parada p) => p.lugar.horario == null
    ? tr(
        'opening hours not provided, check before you go',
        'horário não informado, confira antes de ir',
      )
    : tr('open at that time', 'aberto nesse horário');

/// Lido logo antes do lugar, e não junto com as outras paradas.
class CabecalhoDaParada extends StatelessWidget {
  const CabecalhoDaParada(
    this.numero,
    this.parada, {
    required this.detalhe,
    super.key,
  });

  final int numero;
  final Parada parada;
  final String detalhe;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final (de, ate) = (
      _hora(parada.chegada, parada),
      _hora(parada.saida, parada),
    );
    return Semantics(
      container: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: tr('$numero. $de to $ate', '$numero. $de às $ate'),
              style: textos.titleMedium,
            ),
            TextSpan(
              text: '\n$detalhe',
              style: textos.bodyMedium?.copyWith(
                color: CoresApp.of(context).textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeitoPorRegras extends StatelessWidget {
  const FeitoPorRegras({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: Text(
      tr(
        "Made by the app's own rules, without artificial intelligence. Times are estimates.",
        'Feito por regras do app, sem inteligência artificial. Os '
            'tempos são estimados.',
      ),
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: CoresApp.of(context).textoSecundario),
    ),
  );
}
