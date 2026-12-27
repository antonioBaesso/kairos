import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/campo_busca.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/busca_cidades.dart';
import '../../domain/cidade.dart';

/// Busca e lista de cidades. [topo], se houver, rola junto com a lista.
class EscolhaCidade extends ConsumerStatefulWidget {
  const EscolhaCidade({
    required this.topo,
    required this.aoEscolher,
    super.key,
  });

  final Widget? topo;
  final ValueChanged<Cidade> aoEscolher;

  @override
  ConsumerState<EscolhaCidade> createState() => _EscolhaCidadeState();
}

class _EscolhaCidadeState extends ConsumerState<EscolhaCidade> {
  // Guardado aqui porque o campo rola com a lista e pode ser descartado
  final _campo = TextEditingController();

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:texto, :cidades) = ref.watch(buscaCidadesProvider);
    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(Espacos.md),
      itemCount: cidades.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: Espacos.xs),
      itemBuilder: (context, i) {
        if (i > 0) {
          final cidade = cidades[i - 1];
          return LinhaToque(
            icone: Icones.pin,
            titulo: cidade.nome,
            detalhe: cidade.regiao,
            aoTocar: () => widget.aoEscolher(cidade),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.topo case final topo?) ...[
              topo,
              const SizedBox(height: Espacos.lg),
            ],
            CampoBusca(
              // Continua o mesmo, e com o teclado, quando [topo] sai
              key: const ValueKey('campo'),
              controle: _campo,
              rotulo: tr('Search for a city', 'Buscar cidade'),
              aoDigitar: ref.read(buscaCidadesProvider.notifier).buscar,
            ),
            if (cidades.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Espacos.lg),
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    tr(
                      'No city found for "$texto".',
                      'Nenhuma cidade encontrada com "$texto".',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
