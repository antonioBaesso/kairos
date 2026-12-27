import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/campo_busca.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/busca_cidades.dart';
import '../../domain/cidade.dart';

/// Busca e lista de cidades. [topo] rola junto com a lista.
class EscolhaCidade extends ConsumerStatefulWidget {
  const EscolhaCidade({
    required this.topo,
    required this.aoEscolher,
    super.key,
  });

  final Widget topo;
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
        if (i > 0) return _ItemCidade(cidades[i - 1], widget.aoEscolher);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            widget.topo,
            const SizedBox(height: Espacos.lg),
            CampoBusca(
              controle: _campo,
              rotulo: 'Buscar cidade',
              aoDigitar: ref.read(buscaCidadesProvider.notifier).buscar,
            ),
            if (cidades.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Espacos.lg),
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    'Nenhuma cidade encontrada com "$texto".',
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

class _ItemCidade extends StatelessWidget {
  const _ItemCidade(this.cidade, this.aoEscolher);

  final Cidade cidade;
  final ValueChanged<Cidade> aoEscolher;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Material(
      color: cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: alvoDeToque,
        leading: Icone(Icones.pin, cor: cores.acao),
        title: Text(cidade.nome, style: textos.titleMedium),
        subtitle: Text(
          cidade.regiao,
          style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
        ),
        trailing: Icone(Icones.seta, cor: cores.acao, tamanho: 16),
        onTap: () => aoEscolher(cidade),
      ),
    );
  }
}
