import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/campo_busca.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:material_ui/material_ui.dart';

import '../application/busca_destinos.dart';

/// Nulo se a pessoa fechar sem escolher.
Future<Cidade?> escolherDestino(BuildContext context) async {
  Cidade? escolhida;
  await abrirFolha(
    context,
    nome: tr('Destination', 'Destino'),
    mostrarNome: true,
    child: _Destinos((cidade) => escolhida = cidade),
  );
  return escolhida;
}

class _Destinos extends ConsumerStatefulWidget {
  const _Destinos(this.aoEscolher);

  final ValueChanged<Cidade> aoEscolher;

  @override
  ConsumerState<_Destinos> createState() => _DestinosState();
}

class _DestinosState extends ConsumerState<_Destinos> {
  final _campo = TextEditingController();

  @override
  void dispose() {
    _campo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:texto, :cidades) = ref.watch(buscaDestinosProvider);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.md,
        Espacos.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      children: [
        CampoBusca(
          controle: _campo,
          rotulo: tr('Search for a city', 'Buscar cidade'),
          aoDigitar: ref.read(buscaDestinosProvider.notifier).buscar,
        ),
        const SizedBox(height: Espacos.sm),
        if (cidades.isEmpty)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              tr(
                'No city found for "$texto".',
                'Nenhuma cidade encontrada com "$texto".',
              ),
            ),
          ),
        for (final c in cidades)
          Padding(
            padding: const EdgeInsets.only(bottom: Espacos.xs),
            child: LinhaToque(
              naFolha: true,
              icone: Icones.pin,
              titulo: c.nome,
              detalhe: c.regiao,
              aoTocar: () {
                widget.aoEscolher(c);
                Navigator.pop(context);
              },
            ),
          ),
      ],
    );
  }
}
