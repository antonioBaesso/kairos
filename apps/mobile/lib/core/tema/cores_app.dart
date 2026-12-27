import 'package:material_ui/material_ui.dart';

/// Cores que as telas podem usar. Os valores de cada tema ficam em `app/tema/`.
@immutable
final class CoresApp extends ThemeExtension<CoresApp> {
  const CoresApp({
    required this.fundo,
    required this.superficie,
    required this.superficieDestaque,
    required this.painel,
    required this.painelCartao,
    required this.painelItem,
    required this.texto,
    required this.textoSecundario,
    required this.acao,
    required this.sobreAcao,
    required this.selo,
    required this.sobreSelo,
    required this.mapaPapel,
    required this.mapaTinta,
    required this.pelicula,
    required this.sobreCategoria,
    required this.balada,
    required this.bar,
    required this.restaurante,
    required this.cinema,
    required this.turismo,
  });

  final Color fundo;
  final Color superficie;
  final Color superficieDestaque;

  /// Folha que sobe sobre o mapa, e o que fica em cima dela.
  final Color painel;
  final Color painelCartao;
  final Color painelItem;
  final Color texto;
  final Color textoSecundario;
  final Color acao;
  final Color sobreAcao;
  final Color selo;
  final Color sobreSelo;

  /// Cor do que é claro e do que é escuro no mapa.
  final Color mapaPapel;
  final Color mapaTinta;

  /// Aro e reflexo das bolhas.
  final Color pelicula;

  /// Ícone sobre a cor de uma categoria.
  final Color sobreCategoria;
  final Color balada;
  final Color bar;
  final Color restaurante;
  final Color cinema;
  final Color turismo;

  static CoresApp of(BuildContext context) =>
      Theme.of(context).extension<CoresApp>()!;

  /// As cores são definidas por tema; não há troca de valores isolados.
  @override
  CoresApp copyWith() => this;

  @override
  CoresApp lerp(covariant CoresApp? other, double t) {
    if (other == null) return this;
    Color entre(Color a, Color b) => Color.lerp(a, b, t)!;
    return CoresApp(
      fundo: entre(fundo, other.fundo),
      superficie: entre(superficie, other.superficie),
      superficieDestaque: entre(superficieDestaque, other.superficieDestaque),
      painel: entre(painel, other.painel),
      painelCartao: entre(painelCartao, other.painelCartao),
      painelItem: entre(painelItem, other.painelItem),
      texto: entre(texto, other.texto),
      textoSecundario: entre(textoSecundario, other.textoSecundario),
      acao: entre(acao, other.acao),
      sobreAcao: entre(sobreAcao, other.sobreAcao),
      selo: entre(selo, other.selo),
      sobreSelo: entre(sobreSelo, other.sobreSelo),
      mapaPapel: entre(mapaPapel, other.mapaPapel),
      mapaTinta: entre(mapaTinta, other.mapaTinta),
      pelicula: entre(pelicula, other.pelicula),
      sobreCategoria: entre(sobreCategoria, other.sobreCategoria),
      balada: entre(balada, other.balada),
      bar: entre(bar, other.bar),
      restaurante: entre(restaurante, other.restaurante),
      cinema: entre(cinema, other.cinema),
      turismo: entre(turismo, other.turismo),
    );
  }
}
