import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

/// Linha de lista que leva a outro lugar, com ícone, título e detalhe.
class LinhaToque extends StatelessWidget {
  const LinhaToque({
    required this.icone,
    required this.titulo,
    required this.aoTocar,
    this.detalhe,
    this.fim,
    this.naFolha = false,
    super.key,
  });

  final Icones icone;
  final String titulo;
  final String? detalhe;

  /// No lugar da seta.
  final Widget? fim;

  /// Dentro de uma folha o fundo é outro, e a linha precisa destacar dele.
  final bool naFolha;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Material(
      color: naFolha ? cores.painelItem : cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: alvoDeToque,
        leading: Icone(icone, cor: cores.acao),
        title: Text(titulo, style: textos.titleMedium),
        subtitle: detalhe == null
            ? null
            : Text(
                detalhe!,
                style: textos.bodyMedium?.copyWith(
                  color: cores.textoSecundario,
                ),
              ),
        trailing:
            fim ??
            Icone(Icones.seta, cor: cores.acao, tamanho: Tamanhos.iconePequeno),
        onTap: aoTocar,
      ),
    );
  }
}
