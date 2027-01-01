import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minhas_viagens.dart';
import '../domain/viagem.dart';
import 'textos_viagem.dart';

class TelaViagens extends ConsumerWidget {
  const TelaViagens({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nova = FilledButton(
      onPressed: () => context.push(Caminhos.novaViagem),
      child: Text(tr('New trip', 'Nova viagem')),
    );
    return Pagina(
      titulo: tr('My trips', 'Minhas viagens'),
      child: ComViagens(
        construir: (viagens) => viagens.isEmpty
            ? Aviso(
                icone: Icons.luggage_outlined,
                titulo: tr('No trips yet', 'Nenhuma viagem ainda'),
                texto: tr(
                  'Create a trip and save the places you want to visit. Trips are stored on this device.',
                  'Crie uma viagem e guarde nela os lugares que quer '
                      'conhecer. Elas ficam guardadas no aparelho.',
                ),
                acao: nova,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(Espacos.md),
                      itemCount: viagens.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: Espacos.xs),
                      itemBuilder: (context, i) {
                        final v = viagens[i];
                        return LinhaToque(
                          icone: Icones.aviao,
                          titulo: v.nome,
                          detalhe:
                              '${v.destino.nomeCompleto}\n'
                              '${periodoEscrito(v)} · '
                              '${quantosLugares(v.lugares.length)}',
                          aoTocar: () => context.push(Caminhos.viagem(v.id)),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Espacos.md),
                    child: nova,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Mostra carregando ou erro até haver viagens para [construir]. Os lugares
/// escondidos não chegam lá, mas continuam guardados.
class ComViagens extends ConsumerWidget {
  const ComViagens({required this.construir, super.key});

  final Widget Function(List<Viagem> viagens) construir;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(minhasViagensProvider)) {
        ViagensCarregando() => Center(
          child: CircularProgressIndicator(
            semanticsLabel: tr('Opening your trips', 'Abrindo suas viagens'),
          ),
        ),
        ViagensProntas(:final viagens) => construir([
          for (final v in viagens)
            v.comLugares([
              for (final l in v.lugares)
                if (ref.watch(filtroDasViagensProvider).permite(l.ponto)) l,
            ]),
        ]),
        ViagensIndisponiveis(:final falha) => Aviso(
          anunciar: true,
          icone: Icons.error_outline,
          titulo: tr('Something went wrong', 'Algo deu errado'),
          texto: falha.mensagem,
          acao: FilledButton(
            onPressed: ref.read(minhasViagensProvider.notifier).tentarDeNovo,
            child: Text(tr('Try again', 'Tentar de novo')),
          ),
        ),
      };
}

class ViagemNaoEncontrada extends StatelessWidget {
  const ViagemNaoEncontrada({super.key});

  @override
  Widget build(BuildContext context) => Aviso(
    icone: Icons.luggage_outlined,
    titulo: tr('Trip not found', 'Viagem não encontrada'),
    texto: tr('It may have been deleted.', 'Ela pode ter sido apagada.'),
  );
}
