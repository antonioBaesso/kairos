import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/atalho.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_favoritos.dart';

/// Leva da pesquisa aos favoritos e diz quantos são. [soIcone] onde o texto não
/// cabe.
class AtalhoFavoritos extends ConsumerWidget {
  const AtalhoFavoritos({required this.soIcone, super.key});

  final bool soIcone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sem ter lido, não dá para dizer que não há nenhum
    final quantos = ref.watch(favoritosVisiveisProvider)?.length;
    final nome = [
      tr('Favorites', 'Favoritos'),
      if (quantos != null) '($quantos)',
    ].join(' ');
    void abrir() {
      // Senão o teclado volta quando a tela fecha
      FocusManager.instance.primaryFocus?.unfocus();
      context.push(Caminhos.favoritos);
    }

    return soIcone
        ? IconButton(
            tooltip: nome,
            style: IconButton.styleFrom(
              foregroundColor: CoresApp.of(context).acao,
              minimumSize: const Size.square(alvoDeToque),
            ),
            icon: const Icon(Icons.favorite),
            onPressed: abrir,
          )
        : Atalho(
            icone: (cor) =>
                Icon(Icons.favorite, color: cor, size: Tamanhos.iconePequeno),
            texto: nome,
            aoTocar: abrir,
          );
  }
}
