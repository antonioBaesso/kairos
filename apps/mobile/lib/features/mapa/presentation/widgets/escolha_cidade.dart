import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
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

  OutlineInputBorder _borda(Color cor, [double largura = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Cantos.campo),
        borderSide: BorderSide(color: cor, width: largura),
      );

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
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
            TextField(
              controller: _campo,
              onChanged: ref.read(buscaCidadesProvider.notifier).buscar,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                label: const Text('Buscar cidade'),
                floatingLabelBehavior: FloatingLabelBehavior.auto,
                filled: true,
                fillColor: cores.superficie,
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(Espacos.sm),
                  child: Icone(Icones.busca, cor: cores.acao),
                ),
                enabledBorder: _borda(cores.acao.withValues(alpha: 0.4)),
                focusedBorder: _borda(cores.acao, 2),
              ),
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
