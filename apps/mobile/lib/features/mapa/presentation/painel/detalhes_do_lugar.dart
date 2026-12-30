import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/detalhes.dart';
import 'links_do_lugar.dart';

/// O que a Wikipédia diz do lugar, com a origem que a licença pede.
class ResumoDoLugar extends StatelessWidget {
  const ResumoDoLugar(this.resumo, {super.key});

  final Resumo resumo;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(resumo.texto, style: Theme.of(context).textTheme.bodyMedium),
      LinkDeOrigem(
        tr('Wikipedia · CC BY-SA 4.0', 'Wikipédia · CC BY-SA 4.0'),
        pagina: resumo.pagina,
      ),
      const SizedBox(height: Espacos.xs),
    ],
  );
}

class ComodidadesDoLugar extends StatelessWidget {
  const ComodidadesDoLugar(this.comodidades, {super.key});

  final List<Comodidade> comodidades;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.md),
      child: Wrap(
        spacing: Espacos.xs,
        runSpacing: Espacos.xs,
        children: [
          for (final c in comodidades)
            DecoratedBox(
              decoration: ShapeDecoration(
                color: cores.painelCartao,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(Cantos.etiqueta),
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Espacos.sm,
                  vertical: Espacos.xxs,
                ),
                child: Text(
                  c.nome,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: cores.texto),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Telefone e Instagram. O toque liga ou abre o perfil.
class ContatosDoLugar extends StatelessWidget {
  const ContatosDoLugar(this.detalhes, {super.key});

  final Detalhes detalhes;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (detalhes.telefone case final telefone?)
        LinhaContato(
          icone: Icones.telefone,
          rotulo: tr('Phone', 'Telefone'),
          texto: telefone,
          destino: Uri(
            scheme: 'tel',
            path: telefone.replaceAll(RegExp(r'[^\d+]'), ''),
          ),
        ),
      if (detalhes.instagram case final perfil?)
        LinhaContato(
          icone: Icones.camera,
          rotulo: 'Instagram',
          texto: '@$perfil',
          destino: Uri.https('www.instagram.com', '/$perfil/'),
        ),
    ],
  );
}
