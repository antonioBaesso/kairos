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

void main() {
  final claro = temaClaro.extension<CoresApp>()!;
  final escuro = temaEscuro.extension<CoresApp>()!;

  test('o tema escuro usa os valores de docs/DESIGN.md', () {
    expect(temaEscuro.brightness, Brightness.dark);
    expect(escuro.fundo, const Color(0xFF101820));
    expect(escuro.superficie, const Color(0xFF1B2733));
    expect(escuro.painel, const Color(0xFF1B2733));
    expect(escuro.texto, const Color(0xFFF4F1EA));
    expect(escuro.textoSecundario, const Color(0xFFA9B4BE));
    expect(escuro.acao, const Color(0xFFFFB547));
    expect(escuro.sobreAcao, const Color(0xFF101820));
  });

  test('o tema claro usa os valores do Figma', () {
    expect(temaClaro.brightness, Brightness.light);
    expect(claro.fundo, const Color(0xFFFAF8F5));
    expect(claro.superficie, const Color(0xFFFFFFFF));
    expect(claro.superficieDestaque, const Color(0xFFEEE8FA));
    expect(claro.texto, const Color(0xFF201A2B));
    expect(claro.textoSecundario, const Color(0xFF635B70));
    expect(claro.acao, const Color(0xFF663BC7));
    expect(claro.selo, const Color(0xFFE1FA83));
    expect(claro.sobreSelo, const Color(0xFF30441F));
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

  test('nenhuma tela ou widget tem cor solta', () {
    final corSolta = RegExp(r'\bColor\(|\bColor\.from|\bColors\.');
    final arquivos = [Directory('lib/features'), Directory('lib/core/widgets')]
        .expand((d) => d.listSync(recursive: true))
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    expect(arquivos, isNotEmpty);
    expect(
      arquivos.where((f) => corSolta.hasMatch(f.readAsStringSync())),
      isEmpty,
    );
  });
}
