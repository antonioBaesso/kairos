import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/tema/tema.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

double _contraste(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

final _corSolta = RegExp(
  r'\bColor\(|\bColor\.from|\b(Cupertino)?Colors\.|\bHS[LV]Color\b',
);

/// Todo o código do app, menos a paleta de cores.
List<String> _codigoDoApp() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path)
        .where((f) => f.endsWith('.dart') && f != 'lib/app/tema/cores.dart')
        .toList();

void main() {
  final claro = temaClaro.extension<CoresApp>()!;
  final escuro = temaEscuro.extension<CoresApp>()!;

  test('o tema escuro usa os valores de docs/DESIGN.md', () {
    expect(temaEscuro.brightness, Brightness.dark);
    expect(escuro.fundo, const Color(0xFF262C37));
    expect(escuro.superficie, const Color(0xFF323B49));
    expect(escuro.painel, const Color(0xFF323B49));
    expect(escuro.texto, const Color(0xFFD1DDE9));
    expect(escuro.textoSecundario, const Color(0xFFA3B6C9));
    expect(escuro.acao, const Color(0xFF89B7DE));
    expect(escuro.sobreAcao, const Color(0xFF262C37));
  });

  test('o tema claro usa os valores de docs/DESIGN.md', () {
    expect(temaClaro.brightness, Brightness.light);
    expect(claro.fundo, const Color(0xFFF4F7FA));
    expect(claro.superficie, const Color(0xFFFFFFFF));
    expect(claro.superficieDestaque, const Color(0xFFE4ECF3));
    expect(claro.texto, const Color(0xFF262C37));
    expect(claro.textoSecundario, const Color(0xFF4A5768));
    expect(claro.acao, const Color(0xFF2D6B98));
    expect(claro.selo, const Color(0xFF89B7DE));
    expect(claro.sobreSelo, const Color(0xFF262C37));
    expect(claro.mapaPapel, const Color(0xFFD1DDE9));
  });

  test('as cores de categoria valem nos dois temas', () {
    for (final cores in [claro, escuro]) {
      expect(cores.balada, const Color(0xFFE86AA6));
      expect(cores.bar, const Color(0xFFF2894B));
      expect(cores.restaurante, const Color(0xFF7CCB8B));
      expect(cores.cinema, const Color(0xFF7FA8F5));
      expect(cores.turismo, const Color(0xFF5CC8C2));
    }
  });

  test('espaços, cantos e alvo de toque seguem o design', () {
    expect(
      [Espacos.xxs, Espacos.xs, Espacos.sm, Espacos.md, Espacos.lg, Espacos.xl],
      [4, 8, 12, 16, 24, 32],
    );
    expect(Cantos.painel, 24);
    expect(Cantos.campo, 16);
    expect(alvoDeToque, 48);
  });

  test('textos têm contraste de pelo menos 4,5 para 1', () {
    for (final c in [claro, escuro]) {
      for (final (texto, fundo) in [
        (c.texto, c.fundo),
        (c.texto, c.superficie),
        (c.texto, c.superficieDestaque),
        (c.textoSecundario, c.fundo),
        (c.textoSecundario, c.superficie),
        (c.textoSecundario, c.painel),
        (c.textoSecundario, c.painelCartao),
        (c.textoSecundario, c.painelItem),
        (c.acao, c.painelCartao),
        (c.acao, c.painelItem),
        (c.sobreAcao, c.acao),
        (c.sobreSelo, c.selo),
      ]) {
        expect(_contraste(texto, fundo), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('a transição entre temas começa e termina nas cores certas', () {
    expect(claro.lerp(escuro, 0).fundo, claro.fundo);
    expect(claro.lerp(escuro, 1).acao, escuro.acao);
  });

  test('o esquema do Material só usa cores do design', () {
    for (final tema in [temaClaro, temaEscuro]) {
      final c = tema.extension<CoresApp>()!, e = tema.colorScheme;
      final design = {
        c.fundo,
        c.superficie,
        c.superficieDestaque,
        c.painel,
        c.texto,
        c.textoSecundario,
        c.acao,
        c.sobreAcao,
      };
      final usadas = {
        'primary': e.primary,
        'onPrimary': e.onPrimary,
        'primaryContainer': e.primaryContainer,
        'onPrimaryContainer': e.onPrimaryContainer,
        'primaryFixed': e.primaryFixed,
        'primaryFixedDim': e.primaryFixedDim,
        'onPrimaryFixed': e.onPrimaryFixed,
        'onPrimaryFixedVariant': e.onPrimaryFixedVariant,
        'secondary': e.secondary,
        'onSecondary': e.onSecondary,
        'secondaryContainer': e.secondaryContainer,
        'onSecondaryContainer': e.onSecondaryContainer,
        'secondaryFixed': e.secondaryFixed,
        'secondaryFixedDim': e.secondaryFixedDim,
        'onSecondaryFixed': e.onSecondaryFixed,
        'onSecondaryFixedVariant': e.onSecondaryFixedVariant,
        'tertiary': e.tertiary,
        'onTertiary': e.onTertiary,
        'tertiaryContainer': e.tertiaryContainer,
        'onTertiaryContainer': e.onTertiaryContainer,
        'tertiaryFixed': e.tertiaryFixed,
        'tertiaryFixedDim': e.tertiaryFixedDim,
        'onTertiaryFixed': e.onTertiaryFixed,
        'onTertiaryFixedVariant': e.onTertiaryFixedVariant,
        'error': e.error,
        'onError': e.onError,
        'errorContainer': e.errorContainer,
        'onErrorContainer': e.onErrorContainer,
        'surface': e.surface,
        'onSurface': e.onSurface,
        'onSurfaceVariant': e.onSurfaceVariant,
        'surfaceDim': e.surfaceDim,
        'surfaceBright': e.surfaceBright,
        'surfaceContainerLowest': e.surfaceContainerLowest,
        'surfaceContainerLow': e.surfaceContainerLow,
        'surfaceContainer': e.surfaceContainer,
        'surfaceContainerHigh': e.surfaceContainerHigh,
        'surfaceContainerHighest': e.surfaceContainerHighest,
        'surfaceTint': e.surfaceTint,
        'outline': e.outline,
        'outlineVariant': e.outlineVariant,
        'inverseSurface': e.inverseSurface,
        'onInverseSurface': e.onInverseSurface,
        'inversePrimary': e.inversePrimary,
      };

      expect(
        usadas.entries
            .where((x) => !design.contains(x.value))
            .map((x) => x.key),
        isEmpty,
        reason: '${tema.brightness}',
      );
      for (final (texto, fundo) in [
        (e.error, c.painel),
        (e.onError, e.error),
        (e.onPrimaryContainer, e.primaryContainer),
        (e.onSecondaryContainer, e.secondaryContainer),
        (e.onTertiaryContainer, e.tertiaryContainer),
        (e.onErrorContainer, e.errorContainer),
        (e.onInverseSurface, e.inverseSurface),
        (e.inversePrimary, e.inverseSurface),
      ]) {
        expect(_contraste(texto, fundo), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('a busca por cor solta reconhece todas as formas de criar cor', () {
    for (final codigo in [
      'Color(0xFF123456)',
      'Color.fromARGB(255, 1, 2, 3)',
      'Colors.red',
      'CupertinoColors.systemRed',
      'HSLColor.fromAHSL(1, 0, 1, 1)',
      'HSVColor.fromAHSV(1, 0, 1, 1)',
    ]) {
      expect(_corSolta.hasMatch(codigo), isTrue, reason: codigo);
    }
  });

  test('só a paleta do tema define cores', () {
    final arquivos = _codigoDoApp();

    expect(arquivos, contains('lib/app/rotas.dart'));
    expect(
      arquivos.where((f) => _corSolta.hasMatch(File(f).readAsStringSync())),
      isEmpty,
    );
  });
}
