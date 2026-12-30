import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/distancia.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_favoritos.dart';
import '../domain/favorito.dart';

typedef AcaoFavorito = void Function(BuildContext context, Favorito favorito);

/// Os lugares favoritos, que abrem mesmo sem conexão.
class TelaFavoritos extends ConsumerStatefulWidget {
  const TelaFavoritos({
    required this.miniatura,
    required this.abrir,
    required this.verNoMapa,
    super.key,
  });

  final Widget Function(PontoInteresse lugar) miniatura;

  /// Mostra os detalhes do lugar.
  final AcaoFavorito abrir;
  final AcaoFavorito verNoMapa;

  @override
  ConsumerState<TelaFavoritos> createState() => _TelaFavoritosState();
}

class _TelaFavoritosState extends ConsumerState<TelaFavoritos> {
  String? _erro;

  MeusFavoritos get _favoritos => ref.read(meusFavoritosProvider.notifier);

  Future<void> _tirar(Favorito favorito) async {
    final resultado = await _favoritos.tirar(favorito.chave);
    if (!mounted) return;
    setState(
      () => _erro = switch (resultado) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Favorites', 'Favoritos'),
    child: switch (ref.watch(meusFavoritosProvider)) {
      FavoritosCarregando() => Center(
        child: CircularProgressIndicator(
          semanticsLabel: tr(
            'Opening your favorites',
            'Abrindo seus favoritos',
          ),
        ),
      ),
      FavoritosIndisponiveis(:final falha) => Aviso(
        anunciar: true,
        icone: Icons.error_outline,
        titulo: tr('Something went wrong', 'Algo deu errado'),
        texto: falha.mensagem,
        acao: FilledButton(
          onPressed: _favoritos.tentarDeNovo,
          child: Text(tr('Try again', 'Tentar de novo')),
        ),
      ),
      FavoritosProntos() => _prontos(
        ref.watch(favoritosVisiveisProvider) ?? const [],
      ),
    },
  );

  Widget _prontos(List<Favorito> favoritos) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: favoritos.isEmpty
            ? Aviso(
                icone: Icons.favorite_border,
                titulo: tr('No favorites yet', 'Nenhum favorito ainda'),
                texto: tr(
                  'Open a place on the map and tap the heart. Favorites are stored on this device and open even offline.',
                  'Abra um lugar no mapa e toque no coração. Os favoritos '
                      'ficam guardados no aparelho e abrem mesmo sem conexão.',
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(Espacos.md),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SeloDemonstracao(
                      dadosFicticios: favoritos.any((f) => f.ficticio),
                    ),
                  ),
                  for (final f in favoritos)
                    Padding(
                      key: ValueKey(f.chave),
                      padding: const EdgeInsets.only(top: Espacos.xs),
                      child: _Item(
                        f,
                        miniatura: widget.miniatura(f.ponto),
                        aoAbrir: () => widget.abrir(context, f),
                        aoVerNoMapa: () => widget.verNoMapa(context, f),
                        aoTirar: () => _tirar(f),
                      ),
                    ),
                ],
              ),
      ),
      RecadoErro(_erro),
    ],
  );
}

class _Item extends ConsumerWidget {
  const _Item(
    this.favorito, {
    required this.miniatura,
    required this.aoAbrir,
    required this.aoVerNoMapa,
    required this.aoTirar,
  });

  final Favorito favorito;
  final Widget miniatura;
  final VoidCallback aoAbrir;
  final VoidCallback aoVerNoMapa;
  final VoidCallback aoTirar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final lugar = favorito.ponto;
    final metros = ref
        .watch(contextoFavoritosProvider)
        .centro
        ?.distanciaAte(lugar.local);
    String detalhe(String Function(double) distancia) => [
      [lugar.categoria.nome, if (metros != null) distancia(metros)].join(' · '),
      ?lugar.endereco,
    ].join('\n');

    return Material(
      color: cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            minTileHeight: Tamanhos.linhaDeLugar,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(Cantos.etiqueta),
              child: SizedBox.square(
                dimension: Tamanhos.miniatura,
                child: miniatura,
              ),
            ),
            title: Text(lugar.nome, style: textos.titleMedium),
            subtitle: Text(
              detalhe(distanciaCurta),
              semanticsLabel: detalhe(distanciaFalada),
              style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
            ),
            onTap: aoAbrir,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espacos.xs),
            child: Wrap(
              children: [
                TextButton(
                  onPressed: aoVerNoMapa,
                  child: Text(
                    tr('See on the map', 'Ver no mapa'),
                    semanticsLabel: tr(
                      'See ${lugar.nome} on the map',
                      'Ver ${lugar.nome} no mapa',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: aoTirar,
                  child: Text(
                    tr('Remove', 'Remover'),
                    semanticsLabel: tr(
                      'Remove ${lugar.nome} from favorites',
                      'Remover ${lugar.nome} dos favoritos',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
