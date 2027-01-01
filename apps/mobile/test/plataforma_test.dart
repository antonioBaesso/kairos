import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/tema/cores.dart';

void main() {
  test('Android pede localização só com o app em uso', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    // Sem INTERNET aqui, o mapa só falharia na versão publicada
    expect(manifesto, contains('android.permission.INTERNET'));
    expect(manifesto, contains('android.permission.ACCESS_FINE_LOCATION'));
    expect(manifesto, contains('android.permission.ACCESS_COARSE_LOCATION'));
    expect(manifesto, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });

  test('iOS explica a localização e só a usa com o app aberto', () {
    final info = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      info,
      matches(
        RegExp(
          r'<key>NSLocationWhenInUseUsageDescription</key>\s*'
          r'<string>[^<]{20,}</string>',
        ),
      ),
    );
    expect(info, isNot(contains('NSLocationAlways')));
    expect(
      File('ios/Runner/pt-BR.lproj/InfoPlist.strings').readAsStringSync(),
      matches(r'NSLocationWhenInUseUsageDescription = "[^"]{20,}";'),
    );
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('InfoPlist.strings in Resources */,'),
    );
  });

  test('nenhum dos dois pede acesso à agenda', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifesto, contains('android.intent.action.INSERT'));
    expect(manifesto, isNot(contains('_CALENDAR')));
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      isNot(contains('NSCalendars')),
    );
  });

  test('o microfone é opcional e explicado nos dois', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifesto, contains('android.permission.RECORD_AUDIO'));
    expect(
      manifesto,
      matches(r'android.hardware.microphone" android:required="false"'),
    );
    expect(manifesto, contains('android.speech.RecognitionService'));
    expect(manifesto, isNot(contains('BLUETOOTH')));
    final info = File('ios/Runner/Info.plist').readAsStringSync();
    final portugues = File('ios/Runner/pt-BR.lproj/InfoPlist.strings')
        .readAsStringSync();
    for (final chave in [
      'NSMicrophoneUsageDescription',
      'NSSpeechRecognitionUsageDescription',
    ]) {
      expect(
        info,
        matches(RegExp('<key>$chave</key>\\s*<string>[^<]{20,}</string>')),
      );
      expect(portugues, matches('$chave = "[^"]{20,}";'));
    }
  });

  test('nome próprio nos dois sistemas', () {
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:label="Kairos"'),
    );
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      matches(RegExp(r'<key>CFBundleDisplayName</key>\s*<string>Kairos<')),
    );
  });

  test('ícone próprio: azul do app, e no iOS sem transparência', () async {
    const recursos = 'android/app/src/main/res';
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    Future<(int, int, int, int)> cor(String caminho) async {
      final codec = await instantiateImageCodec(
        File(caminho).readAsBytesSync(),
      );
      final imagem = (await codec.getNextFrame()).image;
      final pontos = (await imagem.toByteData())!;
      // No meio da largura, perto do alto: fundo, fora da bolha
      final i = (imagem.width * (imagem.height ~/ 8) + imagem.width ~/ 2) * 4;
      return (
        pontos.getUint8(i),
        pontos.getUint8(i + 1),
        pontos.getUint8(i + 2),
        pontos.getUint8(i + 3),
      );
    }

    const azul = (0x2D, 0x6B, 0x98, 0xFF);
    for (final d in const ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      expect(await cor('$recursos/mipmap-$d/ic_launcher.png'), azul);
    }
    final conteudo = jsonDecode(
      File('$ios/Contents.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final imagem in conteudo['images'] as List) {
      final arquivo = '$ios/${(imagem as Map)['filename']}';
      expect(await cor(arquivo), azul, reason: arquivo);
      // Tipo de cor 2 do PNG: RGB, sem canal alfa, como a App Store exige
      expect(File(arquivo).readAsBytesSync()[25], 2, reason: arquivo);
    }
    expect(
      File('$recursos/mipmap-anydpi-v26/ic_launcher.xml').readAsStringSync(),
      allOf(contains('icone_fundo'), contains('ic_launcher_foreground')),
    );
    expect(
      File('$recursos/values/colors.xml').readAsStringSync(),
      contains('<color name="icone_fundo">#2D6B98</color>'),
    );
  });

  test('a abertura tem a cor de fundo do app nos dois temas', () {
    String ler(String caminho) => File(caminho).readAsStringSync();
    String hex(Color cor) =>
        cor.toARGB32().toRadixString(16).substring(2).toUpperCase();
    final (clara, escura) = (hex(coresClaras.fundo), hex(coresEscuras.fundo));

    const recursos = 'android/app/src/main/res';
    for (final (pasta, cor) in [('values', clara), ('values-night', escura)]) {
      expect(
        ler('$recursos/$pasta/colors.xml'),
        contains('<color name="abertura">#$cor</color>'),
      );
      expect(ler('$recursos/$pasta/styles.xml'), contains('@color/abertura'));
    }

    const ios = 'ios/Runner';
    expect(
      ler('$ios/Base.lproj/LaunchScreen.storyboard'),
      contains('<color key="backgroundColor" name="Abertura"/>'),
    );
    final cores = jsonDecode(
      ler('$ios/Assets.xcassets/Abertura.colorset/Contents.json'),
    ) as Map<String, dynamic>;
    expect(
      [
        for (final item in (cores['colors'] as List).cast<Map>())
          [
            for (final canal in const ['red', 'green', 'blue'])
              ((item['color'] as Map)['components'] as Map)[canal],
          ].join().replaceAll('0x', ''),
      ],
      [clara, escura],
    );
    expect(((cores['colors'] as List).last as Map)['appearances'], [
      {'appearance': 'luminosity', 'value': 'dark'},
    ]);
  });
  test('os lembretes sobrevivem ao reinício, e a versão final tem o ícone', () {
    const pasta = 'android/app/src/main';
    final manifesto = File('$pasta/AndroidManifest.xml').readAsStringSync();
    for (final trecho in [
      'flutterlocalnotifications.ScheduledNotificationReceiver',
      'flutterlocalnotifications.ScheduledNotificationBootReceiver',
      'android.intent.action.BOOT_COMPLETED',
    ]) {
      expect(manifesto, contains(trecho));
    }
    expect(File('$pasta/res/drawable/ic_notificacao.xml').existsSync(), isTrue);
    expect(
      File('$pasta/res/raw/keep.xml').readAsStringSync(),
      contains('@drawable/ic_notificacao'),
    );
  });

  test('o widget não pede permissão, não aparece bloqueado e usa o tema', () {
    final manifesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    // As duas últimas são dos lembretes; nenhuma é do widget nem de hora exata
    expect(
      [
        for (final p in RegExp(
          r'<uses-permission[^>]*android:name="android\.permission\.(\w+)"',
        ).allMatches(manifesto))
          p[1],
      ],
      unorderedEquals([
        'INTERNET',
        'ACCESS_COARSE_LOCATION',
        'ACCESS_FINE_LOCATION',
        'RECORD_AUDIO',
        'POST_NOTIFICATIONS',
        'RECEIVE_BOOT_COMPLETED',
      ]),
    );
    expect('<uses-permission'.allMatches(manifesto), hasLength(6));
    for (final nome in ['WidgetKairos', 'Resumo']) {
      final kotlin = File(
        'android/app/src/main/kotlin/br/com/baesso/kairos/$nome.kt',
      ).readAsStringSync();
      for (final proibido in ['java.net', 'android.net', 'android.location']) {
        expect(kotlin, isNot(contains(proibido)), reason: nome);
      }
    }
    const pasta = 'android/app/src/main/res';
    expect(
      File('$pasta/xml/widget_kairos.xml').readAsStringSync(),
      contains('android:updatePeriodMillis="1800000"'),
    );
    expect(
      File('$pasta/xml/widget_kairos.xml').readAsStringSync(),
      contains('android:widgetCategory="home_screen"'),
    );
    for (final (arquivo, cores) in [
      ('values', coresClaras),
      ('values-night', coresEscuras),
    ]) {
      final xml = File('$pasta/$arquivo/colors.xml').readAsStringSync();
      for (final (nome, cor) in [
        ('fundo', cores.painel),
        ('texto', cores.texto),
        ('secundario', cores.textoSecundario),
        ('acao', cores.acao),
        ('sobre_acao', cores.sobreAcao),
        ('selo', cores.selo),
        ('sobre_selo', cores.sobreSelo),
      ]) {
        final hex = (cor.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase();
        expect(xml, contains('"widget_$nome">#${hex.padLeft(6, '0')}<'));
      }
    }
  });
}
