import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:material_ui/material_ui.dart';

import '../application/local_atual.dart';
import 'widgets/escolha_cidade.dart';

/// Busca de cidade: escolher leva o mapa para lá.
class TelaExplorar extends ConsumerWidget {
  const TelaExplorar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final digitando = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Pagina(
      titulo: tr('Explore somewhere else', 'Explorar outro lugar'),
      child: EscolhaCidade(
        aoEscolher: (cidade) {
          ref.read(localAtualProvider.notifier).escolherCidade(cidade);
          context.go(Caminhos.mapa);
        },
        topo: digitando
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.5,
                      child: Text(
                        tr('Where to?', 'Pra onde vamos?'),
                        style: textos.headlineMedium,
                      ),
                    ),
                  ),
                  const SizedBox(height: Espacos.xs),
                  Text(
                    tr(
                      "See what's on in another city or plan a trip.",
                      'Veja o que tem em outra cidade ou monte uma viagem.',
                    ),
                    style: textos.bodyMedium?.copyWith(
                      color: cores.textoSecundario,
                    ),
                  ),
                  const SizedBox(height: Espacos.md),
                  LinhaToque(
                    icone: Icones.aviao,
                    titulo: tr('My trips', 'Minhas viagens'),
                    detalhe: tr(
                      'Create trips and save places to them',
                      'Crie viagens e guarde lugares nelas',
                    ),
                    aoTocar: () => context.push(Caminhos.viagens),
                  ),
                  const SizedBox(height: Espacos.xs),
                  LinhaToque(
                    icone: Icones.relogio,
                    titulo: tr('My itineraries', 'Meus roteiros'),
                    detalhe: tr(
                      'See what you scheduled for each day',
                      'Veja o que você marcou para cada dia',
                    ),
                    aoTocar: () => context.push(Caminhos.roteiros),
                  ),
                  const SizedBox(height: Espacos.xs),
                  LinhaToque(
                    icone: Icones.pin,
                    titulo: tr('Visited places', 'Lugares visitados'),
                    detalhe: tr(
                      'See where you have been',
                      'Veja aonde você já foi',
                    ),
                    aoTocar: () => context.push(Caminhos.visitados),
                  ),
                ],
              ),
      ),
    );
  }
}
