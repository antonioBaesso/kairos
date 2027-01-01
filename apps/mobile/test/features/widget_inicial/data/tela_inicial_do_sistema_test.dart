import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/widget_inicial/data/tela_inicial_do_sistema.dart';

void main() {
  const canal = MethodChannel('kairos/widget');
  final mensageiro =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  tearDown(() => mensageiro.setMockMethodCallHandler(canal, null));

  test('guarda o resumo e pergunta como o app foi aberto', () async {
    final chamadas = <(String, Object?)>[];
    mensageiro.setMockMethodCallHandler(canal, (c) async {
      chamadas.add((c.method, c.arguments));
      return c.method == 'abertura' ? '/favoritos' : null;
    });
    final tela = TelaInicialDoSistema();
    await tela.mostrar('{}');
    expect(await tela.abertura(), '/favoritos');
    expect(chamadas, [('mostrar', '{}'), ('abertura', null)]);
  });

  test('um toque com o app aberto chega; outra chamada não', () async {
    final tela = TelaInicialDoSistema();
    final toques = <String>[];
    tela.toques.listen(toques.add);
    for (final c in const [
      MethodCall('abrir', '/favoritos'),
      MethodCall('abrir', 3),
      MethodCall('outra', '/'),
    ]) {
      await mensageiro.handlePlatformMessage(
        canal.name,
        canal.codec.encodeMethodCall(c),
        (_) {},
      );
    }
    await pumpEventQueue();
    expect(toques, ['/favoritos']);
  });

  test('sem widget no sistema, ou com defeito, o app segue', () async {
    final tela = TelaInicialDoSistema();
    await tela.mostrar('{}');
    expect(await tela.abertura(), isNull);
    mensageiro.setMockMethodCallHandler(
      canal,
      (_) async => throw PlatformException(code: 'x'),
    );
    await tela.mostrar('{}');
    expect(await tela.abertura(), isNull);
  });
}
