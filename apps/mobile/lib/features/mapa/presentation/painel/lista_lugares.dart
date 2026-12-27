import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';
import '../widgets/foto_lugar.dart';
import 'folha.dart';
import 'painel_lugar.dart';

/// Lugares que não couberam no mapa.
Future<void> abrirLista(BuildContext context, List<PontoInteresse> lugares) =>
    abrirFolha(
      context,
      ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          Padding(
            // Deixa livre o botão de fechar
            padding: const EdgeInsets.only(
              top: Espacos.md,
              right: alvoDeToque + Espacos.md,
            ),
            child: Semantics(
              header: true,
              child: Text(
                'Mais lugares por aqui',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          const SizedBox(height: Espacos.lg),
          for (final l in lugares) ItemLugar(l),
        ],
      ),
    );

/// Linha com foto, nome, categoria, distância e situação. Abre o painel.
class ItemLugar extends ConsumerWidget {
  const ItemLugar(this.lugar, {super.key});

  final PontoInteresse lugar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final centro = switch (ref.watch(localAtualProvider)) {
      LocalPronto(:final centro) => centro,
      _ => null,
    };
    final agora = ref.watch(relogioProvider).agora();
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.xs),
      child: Material(
        color: cores.superficie,
        borderRadius: BorderRadius.circular(Cantos.campo),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Espacos.xs,
            vertical: Espacos.xxs,
          ),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(Cantos.etiqueta),
            child: SizedBox.square(
              dimension: 50,
              child: FotoLugar(lugar, tamanhoIcone: 22),
            ),
          ),
          title: Text(lugar.nome, style: textos.titleMedium),
          subtitle: Text(
            [
              lugar.categoria.nome,
              if (centro != null)
                distanciaCurta(centro.distanciaAte(lugar.local)),
              situacaoEscrita(lugar.horario, agora),
            ].join(' · '),
            style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
          ),
          trailing: Icone(Icones.seta, cor: cores.acao, tamanho: 16),
          onTap: () => abrirPainel(context, lugar),
        ),
      ),
    );
  }
}
