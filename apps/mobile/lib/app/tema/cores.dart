import 'package:kairos/core/tema/cores_app.dart';
import 'package:material_ui/material_ui.dart';

/// A paleta do app. As outras cores são tons mais claros ou escuros destas.
const _espuma = Color(0xFFD1DDE9);
const _marAberto = Color(0xFF89B7DE);
const _oceano = Color(0xFF2D6B98);
const _grafite = Color(0xFF262C37);

const _branco = Color(0xFFFFFFFF);
const _espumaClara = Color(0xFFF4F7FA);
const _espumaMedia = Color(0xFFE4ECF3);
const _grafiteClaro = Color(0xFF323B49);

// As categorias ficam fora da paleta: em tons de azul, não daria para
// distingui-las no mapa
const _balada = Color(0xFFE86AA6);
const _bar = Color(0xFFF2894B);
const _restaurante = Color(0xFF7CCB8B);
const _cinema = Color(0xFF7FA8F5);
const _turismo = Color(0xFF5CC8C2);

const coresClaras = CoresApp(
  fundo: _espumaClara,
  superficie: _branco,
  superficieDestaque: _espumaMedia,
  painel: _espumaClara,
  painelCartao: _espumaMedia,
  painelItem: _branco,
  texto: _grafite,
  textoSecundario: Color(0xFF4A5768),
  acao: _oceano,
  sobreAcao: _branco,
  selo: _marAberto,
  sobreSelo: _grafite,
  mapaPapel: _espuma,
  mapaTinta: _oceano,
  pelicula: _branco,
  sobreCategoria: _grafite,
  balada: _balada,
  bar: _bar,
  restaurante: _restaurante,
  cinema: _cinema,
  turismo: _turismo,
);

const coresEscuras = CoresApp(
  fundo: _grafite,
  superficie: _grafiteClaro,
  superficieDestaque: _grafiteClaro,
  painel: _grafiteClaro,
  painelCartao: _grafite,
  painelItem: _grafite,
  texto: _espuma,
  textoSecundario: Color(0xFFA3B6C9),
  acao: _marAberto,
  sobreAcao: _grafite,
  selo: _oceano,
  sobreSelo: _branco,
  mapaPapel: _grafite,
  mapaTinta: _marAberto,
  pelicula: _branco,
  sobreCategoria: _grafite,
  balada: _balada,
  bar: _bar,
  restaurante: _restaurante,
  cinema: _cinema,
  turismo: _turismo,
);
