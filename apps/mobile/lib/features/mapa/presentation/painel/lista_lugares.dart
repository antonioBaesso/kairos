import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';
import '../widgets/foto_lugar.dart';
import 'painel_lugar.dart';

/// Lugares que não couberam no mapa.
Future<void> abrirLista(BuildContext context, List<PontoInteresse> lugares) =>
    abrirFolha(
      context,
      nome: tr('More places around here', 'Mais lugares por aqui'),
      mostrarNome: true,
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          Espacos.md,
          Espacos.xs,
          Espacos.md,
          Espacos.md,
        ),
        children: [for (final l in lugares) ItemLugar(l)],
      ),
    );

/// Linha com foto, nome, categoria, distância e situação. Abre o painel.
class ItemLugar extends ConsumerWidget {
  const ItemLugar(this.lugar, {this.aprende = true, super.key});

  final PontoInteresse lugar;

  /// Se abrir conta como interesse da pessoa.
  final bool aprende;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final centro = switch (ref.watch(localAtualProvider)) {
      LocalPronto(:final centro) => centro,
      _ => null,
    };
    final agora = ref.watch(agoraProvider);
    final metros = centro?.distanciaAte(lugar.local);
    void abrir() {
      // Senão o teclado volta quando o painel fecha
      FocusManager.instance.primaryFocus?.unfocus();
      abrirPainel(context, lugar, aprende: aprende);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.xs),
      child: Semantics(
        container: true,
        button: true,
        onTap: abrir,
        label: lugarFalado(lugar, metros, agora),
        excludeSemantics: true,
        child: Material(
          color: cores.painelItem,
          borderRadius: BorderRadius.circular(Cantos.campo),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            minTileHeight: Tamanhos.linhaDeLugar,
            minVerticalPadding: Espacos.xxs,
            contentPadding: const EdgeInsets.symmetric(horizontal: Espacos.xs),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(Cantos.etiqueta),
              child: SizedBox.square(
                dimension: Tamanhos.miniatura,
                child: FotoLugar(lugar, tamanhoIcone: Tamanhos.iconeMedio),
              ),
            ),
            title: Text(lugar.nome, style: textos.titleMedium),
            subtitle: Text(
              [
                lugar.categoria.nome,
                if (metros != null) distanciaCurta(metros),
                situacaoEscrita(lugar.horario, agora),
              ].join(' · '),
              style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
            ),
            trailing: Icone(
              Icones.seta,
              cor: cores.acao,
              tamanho: Tamanhos.iconePequeno,
            ),
            onTap: abrir,
          ),
        ),
      ),
    );
  }
}
