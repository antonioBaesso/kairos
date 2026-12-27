import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../domain/roteiro.dart';

Future<void> abrirEscolhasDoRoteiro(BuildContext context) => abrirFolha(
  context,
  nome: tr('Plan an itinerary', 'Montar roteiro'),
  mostrarNome: true,
  child: const EscolhasRoteiro(),
);

/// Tempo, tipos de lugar, distância e ritmo do roteiro.
class EscolhasRoteiro extends ConsumerWidget {
  const EscolhasRoteiro({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(preferenciasRoteiroProvider);
    final mudar = ref.read(preferenciasRoteiroProvider.notifier).mudar;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Grupo(tr('When', 'Quando'), [
            _Opcao(
              tr('Now', 'Agora'),
              !p.aNoite,
              () => mudar(p.com(aNoite: false)),
            ),
            _Opcao(
              tr('Tonight', 'Hoje à noite'),
              p.aNoite,
              () => mudar(p.com(aNoite: true)),
            ),
          ]),
          _Grupo(tr('How long', 'Quanto tempo'), [
            for (final h in PreferenciasRoteiro.opcoesDeHoras)
              _Opcao(
                tr('$h hours', '$h horas'),
                p.horas == h,
                () => mudar(p.com(horas: h)),
              ),
          ]),
          _Grupo(tr('Kinds of place', 'Tipos de lugar'), [
            _Opcao(
              tr('Anything', 'Qualquer um'),
              p.tipos.isEmpty,
              () => mudar(p.com(tipos: const {})),
            ),
            for (final c in Categoria.values)
              _Opcao(
                c.nome,
                p.tipos.contains(c),
                () => mudar(
                  p.com(
                    tipos: p.tipos.contains(c)
                        ? p.tipos.difference({c})
                        : {...p.tipos, c},
                  ),
                ),
              ),
          ]),
          _Grupo(tr('Maximum distance', 'Distância máxima'), [
            for (final km in PreferenciasRoteiro.opcoesDeKm)
              _Opcao('$km km', p.km == km, () => mudar(p.com(km: km))),
          ]),
          _Grupo(tr('Pace', 'Ritmo'), [
            for (final r in Ritmo.values)
              _Opcao(r.nome, p.ritmo == r, () => mudar(p.com(ritmo: r))),
          ]),
          const SizedBox(height: Espacos.xs),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(conversaProvider.notifier).perguntar(p.porEscrito);
            },
            child: Text(tr('Plan an itinerary', 'Montar roteiro')),
          ),
        ],
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo(this.titulo, this.opcoes);

  final String titulo;
  final List<Widget> opcoes;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Espacos.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
        ),
        Wrap(spacing: Espacos.xs, children: opcoes),
      ],
    ),
  );
}

class _Opcao extends StatelessWidget {
  const _Opcao(this.nome, this.escolhida, this.aoTocar);

  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return ChoiceChip(
      label: Text(nome),
      selected: escolhida,
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      backgroundColor: cores.painelItem,
      selectedColor: cores.acao,
      side: BorderSide(color: cores.acao),
      labelStyle: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: escolhida ? cores.sobreAcao : cores.texto),
      onSelected: (_) => aoTocar(),
    );
  }
}
