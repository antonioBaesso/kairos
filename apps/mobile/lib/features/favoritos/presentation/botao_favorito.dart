import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_favoritos.dart';

/// Coração do painel do lugar. O que der errado aparece em [RecadoFavorito].
class BotaoFavorito extends ConsumerWidget {
  const BotaoFavorito(this.lugar, {required this.ficticio, super.key});

  final PontoInteresse lugar;
  final bool ficticio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final favorito = switch (ref.watch(meusFavoritosProvider)) {
      final FavoritosProntos f => f.tem(
        chaveDoLugar(lugar, ficticio: ficticio),
      ),
      _ => false,
    };
    return IconButton.filled(
      style: IconButton.styleFrom(
        backgroundColor: cores.painelItem,
        foregroundColor: cores.acao,
        minimumSize: const Size.square(alvoDeToque),
      ),
      tooltip: favorito
          ? tr('Remove from favorites', 'Tirar dos favoritos')
          : tr('Add to favorites', 'Adicionar aos favoritos'),
      icon: Icon(favorito ? Icons.favorite : Icons.favorite_border),
      onPressed: () => ref
          .read(coracaoProvider.notifier)
          .marcar(lugar, ficticio: ficticio, favorito: !favorito),
    );
  }
}

/// Por que o último toque no coração não valeu.
class RecadoFavorito extends ConsumerWidget {
  const RecadoFavorito({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      RecadoErro(ref.watch(coracaoProvider)?.mensagem);
}
