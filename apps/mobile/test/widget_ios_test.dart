import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/tema/cores.dart';

/// O código do widget do iOS nunca foi compilado. Isto só confere, pelo texto,
/// que ele combina com o do Android e com o que o app escreve.
void main() {
  const pasta = 'ios/WidgetKairos';
  String ler(String nome) => File('$pasta/$nome').readAsStringSync();

  test('lê todos os campos que o app escreve, na mesma versão', () {
    final exemplo = jsonDecode(
      File('android/app/src/test/resources/resumo.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final campos = {
      for (final m in RegExp(
        r'^ +let (\w+): \S+$',
        multiLine: true,
      ).allMatches(ler('Resumo.swift')))
        m[1],
    };
    final roteiro = (exemplo['roteiros']! as List).first as Map;
    expect(campos, {...exemplo.keys, ...roteiro.keys});
    expect(
      ler('Resumo.swift'),
      contains('vazio = Resumo(versao: ${exemplo['versao']},'),
    );
  });

  test('o grupo e o canal são os mesmos nos dois lados', () {
    const grupo = 'group.br.com.baesso.kairos';
    expect(ler('Resumo.swift'), contains('"$grupo"'));
    expect(
      ler('WidgetKairos.entitlements'),
      contains('<string>$grupo</string>'),
    );
    final ponte = ler('PonteDoWidget.swift');
    for (final nome in ['kairos/widget', 'mostrar', 'abertura', 'abrir']) {
      expect(ponte, contains('"$nome"'));
    }
    expect(ponte, contains('scheme == "kairos-widget"'));
    final fonte = ler('WidgetKairos.swift');
    expect(fonte, contains('"kairos-widget://abrir'));
    for (final caminho in ['"/"', '"/favoritos"', r'"/roteiros/\($0.id)"']) {
      expect(fonte, contains(caminho));
    }
  });

  test('só na tela inicial, sem rede nem localização', () {
    final fonte = ler('WidgetKairos.swift') + ler('Resumo.swift');
    expect(fonte, contains('.supportedFamilies([.systemMedium])'));
    expect(fonte, contains('.privacySensitive()'));
    for (final proibido in ['URLSession', 'CoreLocation', 'CLLocation']) {
      expect(fonte, isNot(contains(proibido)));
    }
  });

  test('as cores são as do app', () {
    final fonte = ler('WidgetKairos.swift');
    for (final (nome, cores) in [
      ('claras', coresClaras),
      ('escuras', coresEscuras),
    ]) {
      final bloco = RegExp('static let $nome = Cores\\(([\\s\\S]*?)\\)\\)')
          .firstMatch(fonte)![1]!;
      final lidas = {
        for (final m in RegExp(r'(\w+): cor\(0x(\w{6})').allMatches(bloco))
          m[1]: m[2],
      };
      String hex(Color c) => (c.toARGB32() & 0xFFFFFF)
          .toRadixString(16)
          .toUpperCase()
          .padLeft(6, '0');
      expect(lidas, {
        'fundo': hex(cores.painel),
        'texto': hex(cores.texto),
        'secundario': hex(cores.textoSecundario),
        'acao': hex(cores.acao),
        'sobreAcao': hex(cores.sobreAcao),
        'selo': hex(cores.selo),
        'sobreSelo': hex(cores.sobreSelo),
      }, reason: nome);
    }
  });

  test('os textos são os do Android, nas duas línguas', () {
    for (final (ios, android) in [
      ('en.lproj', 'values'),
      ('pt-BR.lproj', 'values-pt'),
    ]) {
      final doIos = {
        for (final m in RegExp(
          r'"(\w+)" = "(.*)";',
        ).allMatches(ler('$ios/Localizable.strings')))
          m[1]: m[2]!.replaceAll('%@', r'%1$s'),
      };
      final doAndroid = {
        for (final m
            in RegExp(r'<string name="(\w+)">(.*)</string>').allMatches(
              File('android/app/src/main/res/$android/strings.xml')
                  .readAsStringSync(),
            ))
          m[1]: m[2],
      };
      expect(doIos, doAndroid, reason: ios);
      expect(doIos, hasLength(5));
    }
  });
}
