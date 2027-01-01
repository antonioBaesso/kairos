import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../domain/plano.dart';
import '../domain/roteiro.dart';
import '../domain/roteiro_sugerido.dart';
import '../domain/surpresa.dart';
import '../domain/trajeto_estimado.dart';
import 'fala_roteiro.dart';
import 'falas.dart';

/// Como `itemDoLugarProvider`, mas abrir o lugar não conta como escolha: ver
/// uma surpresa não pode mudar o que o app sabe da pessoa. Ligado em `app/`.
final itemDaSurpresaProvider = Provider<Widget Function(PontoInteresse)>(
  (ref) => throw StateError('itemDaSurpresaProvider precisa ser injetado'),
);

class BalaoDaSurpresa extends ConsumerWidget {
  const BalaoDaSurpresa(this.surpresa, {required this.aoPedirOutra, super.key});

  final Surpresa surpresa;

  /// Nulo quando já houve outra fala depois desta.
  final ValueChanged<PedidoDeSurpresa>? aoPedirOutra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final item = ref.watch(itemDaSurpresaProvider);
    final mapa = ref.watch(noMapaProvider);
    final paradas = surpresa.paradas;
    return Balao(
      cor: CoresApp.of(context).superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mapa.demonstracao) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: SeloDemonstracao(dadosFicticios: true),
            ),
            const SizedBox(height: Espacos.xs),
          ],
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              _resumo(ref.watch(agoraDaConversaProvider)),
              style: textos.bodyMedium,
            ),
          ),
          for (final (i, p) in paradas.indexed) ...[
            const SizedBox(height: Espacos.md),
            CabecalhoDaParada(
              i + 1,
              p,
              detalhe: [
                _detalhe(p, i),
                surpresa.motivo(p),
                if (p.lugar.adulto) tr('Adult place.', 'Lugar adulto.'),
              ].join('\n'),
            ),
            const SizedBox(height: Espacos.xxs),
            item(p.lugar),
          ],
          ?ref
              .watch(acaoDoRoteiroProvider)
              ?.call(RoteiroSugerido.daSurpresa(surpresa)),
          if (aoPedirOutra case final pedir?)
            TextButton(
              onPressed: () => pedir(surpresa.pedido),
              child: Text(tr('Another surprise', 'Outra surpresa')),
            ),
          const SizedBox(height: Espacos.sm),
          const FeitoPorRegras(),
        ],
      ),
    );
  }

  String _resumo(DateTime agora) {
    final (primeira, ultima) = (surpresa.paradas.first, surpresa.paradas.last);
    final de = quandoComeca(
      primeira.chegada,
      agora,
      primeira.lugar.fusoMinutos,
    );
    final ate = horaEscrita(ultima.saida, ultima.lugar.fusoMinutos);
    final km = surpresa.km;
    return [
      if (km > surpresa.pedido.km)
        tr(
          "Two different places didn't fit within ${surpresa.pedido.km} km, so I looked up to $km km.",
          'Não couberam dois lugares diferentes em até ${surpresa.pedido.km} km, '
              'então procurei até $km km.',
        ),
      tr(
        'A surprise up to $km km away, from $de to $ate:',
        'Uma surpresa a até $km km, de $de até $ate:',
      ),
    ].join(' ');
  }

  String _detalhe(Parada p, int i) {
    // A primeira sai de onde a pessoa está, e a conta já foi feita
    final modo = i == 0
        ? surpresa.modoDaPrimeira
        : trajetoEstimado(
            surpresa.paradas[i - 1].lugar.local,
            p.lugar.local,
            surpresa.transporte,
          ).modo;
    return [
      if (modo == Transporte.aPe)
        aPeEscrito(p.minutosAPe)
      else
        tr(
          'About ${p.minutosAPe} min, ${modo.nome.toLowerCase()}',
          'Cerca de ${p.minutosAPe} min, ${modo.nome.toLowerCase()}',
        ),
      horarioDaParada(p),
    ].join(' · ');
  }
}

/// Nada serviu. Não oferece um lugar conhecido no lugar da surpresa.
class BalaoSemSurpresa extends ConsumerWidget {
  const BalaoSemSurpresa(this.pedido, {required this.aoTentar, super.key});

  final PedidoDeSurpresa pedido;
  final ValueChanged<PedidoDeSurpresa>? aoTentar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agora = ref.watch(agoraDaConversaProvider);
    return Balao(
      cor: CoresApp.of(context).superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              tr(
                "I didn't find anything different nearby. Try another time or a longer distance.",
                'Não encontrei nada diferente por perto. Tente outro horário '
                    'ou uma distância maior.',
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (aoTentar case final tentar?)
            for (final p in pedido.outrasTentativas(agora))
              Padding(
                padding: const EdgeInsets.only(top: Espacos.xs),
                child: FilledButton(
                  onPressed: () => tentar(p),
                  child: Text(p.porEscrito(agora), textAlign: TextAlign.center),
                ),
              ),
        ],
      ),
    );
  }
}
