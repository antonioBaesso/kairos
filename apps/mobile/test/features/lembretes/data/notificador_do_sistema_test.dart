import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/lembretes/data/notificador_do_sistema.dart';

import '../../../apoio/roteiros.dart';

const _canal = MethodChannel('dexterous.com/flutter/local_notifications');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mensageiro =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final chamadas = <MethodCall>[];

  void responder(Object? Function(MethodCall) resposta) {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    chamadas.clear();
    mensageiro.setMockMethodCallHandler(_canal, (c) async {
      chamadas.add(c);
      return c.method == 'initialize' ? true : resposta(c);
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(_canal, null));
  }

  final lembrete = (
    id: 7,
    quando: emSaoPaulo(2100, 12, 28, 19),
    titulo: 'Amanhã às 19:00: Bar',
    texto: 'Começa em Lugar a.',
    caminho: '/roteiros/1',
  );

  test('tira os marcados e marca os novos, no instante certo', () async {
    responder((_) => null);
    await NotificadorDoSistema().trocar([lembrete]);
    expect(chamadas.map((c) => c.method), [
      'initialize',
      'cancelAllPendingNotifications',
      'zonedSchedule',
    ]);
    final marcado = (chamadas.last.arguments as Map).cast<String, Object?>();
    expect(marcado['id'], 7);
    expect(marcado['title'], 'Amanhã às 19:00: Bar');
    expect(marcado['payload'], '/roteiros/1');
    expect(marcado['timeZoneName'], 'Etc/UTC');
    expect(marcado['scheduledDateTime'], startsWith('2100-12-28T22:00:00'));
  });

  test('o aviso que já passou não impede os seguintes', () async {
    responder((_) => null);
    await NotificadorDoSistema().trocar([
      (
        id: 7,
        quando: emSaoPaulo(2000, 1, 1),
        titulo: '',
        texto: '',
        caminho: '/',
      ),
      lembrete,
    ]);
    expect(chamadas.where((c) => c.method == 'zonedSchedule'), hasLength(1));
  });

  test('a permissão vem do sistema; com falha, vale como negada', () async {
    responder((c) => c.method == 'areNotificationsEnabled');
    final avisos = NotificadorDoSistema();
    expect(await avisos.permitido(), isTrue);
    expect(await avisos.pedirPermissao(), isFalse);
    responder((_) => throw PlatformException(code: 'x'));
    expect(await NotificadorDoSistema().permitido(), isFalse);
    expect(await NotificadorDoSistema().abertura(), isNull);
  });

  test('o toque que abriu o app diz aonde ir; o ícone do app, não', () async {
    var peloAviso = true;
    responder(
      (_) => {
        'notificationLaunchedApp': peloAviso,
        'notificationResponse': {
          'notificationId': 7,
          'notificationResponseType': 0,
          'payload': '/roteiros/1',
        },
      },
    );
    expect(await NotificadorDoSistema().abertura(), '/roteiros/1');
    peloAviso = false;
    expect(await NotificadorDoSistema().abertura(), isNull);
  });
}
