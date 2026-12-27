import 'package:kairos/core/tema/cores_app.dart';
import 'package:material_ui/material_ui.dart';

const _balada = Color(0xFFE86AA6);
const _bar = Color(0xFFF2894B);
const _restaurante = Color(0xFF7CCB8B);
const _cinema = Color(0xFF7FA8F5);
const _turismo = Color(0xFF5CC8C2);

const _selo = Color(0xFFE1FA83);
const _sobreSelo = Color(0xFF30441F);

/// Valores do Figma.
const coresClaras = CoresApp(
  fundo: Color(0xFFFAF8F5),
  superficie: Color(0xFFFFFFFF),
  superficieDestaque: Color(0xFFEEE8FA),
  painel: Color(0xFFFAF8F5),
  painelCartao: Color(0xFFEEE8FA),
  painelItem: Color(0xFFFFFFFF),
  texto: Color(0xFF201A2B),
  textoSecundario: Color(0xFF635B70),
  acao: Color(0xFF663BC7),
  sobreAcao: Color(0xFFFFFFFF),
  selo: _selo,
  sobreSelo: _sobreSelo,
  mapaPapel: Color(0xFFF6F2FB),
  mapaTinta: Color(0xFF85799A),
  pelicula: Color(0xFFFFFFFF),
  sobreCategoria: Color(0xFF101820),
  balada: _balada,
  bar: _bar,
  restaurante: _restaurante,
  cinema: _cinema,
  turismo: _turismo,
);

/// Valores de docs/DESIGN.md.
const coresEscuras = CoresApp(
  fundo: Color(0xFF101820),
  superficie: Color(0xFF1B2733),
  superficieDestaque: Color(0xFF1B2733),
  painel: Color(0xFF1B2733),
  painelCartao: Color(0xFF101820),
  painelItem: Color(0xFF101820),
  texto: Color(0xFFF4F1EA),
  textoSecundario: Color(0xFFA9B4BE),
  acao: Color(0xFFFFB547),
  sobreAcao: Color(0xFF101820),
  selo: _selo,
  sobreSelo: _sobreSelo,
  mapaPapel: Color(0xFF101820),
  mapaTinta: Color(0xFFA9B4BE),
  pelicula: Color(0xFFFFFFFF),
  sobreCategoria: Color(0xFF101820),
  balada: _balada,
  bar: _bar,
  restaurante: _restaurante,
  cinema: _cinema,
  turismo: _turismo,
);
