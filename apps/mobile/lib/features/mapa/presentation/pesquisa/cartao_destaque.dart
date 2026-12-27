import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/pesquisa.dart';
import '../../domain/agenda.dart';
import '../painel/painel_lugar.dart';
import '../textos.dart';

/// O que está acontecendo mais perto, ou o que começa antes. Some quando
/// ninguém informou programação.
class CartaoDestaque extends ConsumerWidget {
  const CartaoDestaque({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destaque = ref.watch(destaqueProvider);
    if (destaque == null) return const SizedBox.shrink();
    final (:lugar, :oQueFazer) = destaque;
    final agora = ref.watch(agoraProvider);
    final fuso = lugar.fusoMinutos;
    final (selo, titulo, quando) = switch (oQueFazer) {
      Acontecendo(programacao: final p, :final ate) => (
        tr('Now', 'Agora'),
        p.titulo,
        tr(
          'until ${ateQuando(ate, agora, fuso)}',
          'até ${ateQuando(ate, agora, fuso)}',
        ),
      ),
      EmBreve(programacao: final p) => (
        tr('Coming up', 'Em breve'),
        p.titulo,
        tr(
          'starts ${quandoComeca(p.inicio, agora, fuso)}',
          'começa ${quandoComeca(p.inicio, agora, fuso)}',
        ),
      ),
      SemProgramacao() => ('', '', ''),
    };
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.xs),
      child: Semantics(
        container: true,
        button: true,
        child: Material(
          color: cores.painelCartao,
          borderRadius: BorderRadius.circular(Cantos.campo),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => abrirPainel(context, lugar),
            child: Padding(
              padding: const EdgeInsets.all(Espacos.sm),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: cores.selo,
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Espacos.xs,
                        vertical: Espacos.xxs,
                      ),
                      child: Text(
                        selo,
                        style: textos.labelSmall?.copyWith(
                          color: cores.sobreSelo,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: Espacos.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(titulo, style: textos.titleMedium),
                        Text(
                          '${lugar.nome}, $quando',
                          style: textos.bodyMedium?.copyWith(
                            color: cores.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icone(
                    Icones.seta,
                    cor: cores.acao,
                    tamanho: Tamanhos.iconePequeno,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
