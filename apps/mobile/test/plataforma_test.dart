import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
  });
}
