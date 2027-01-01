import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/data/calendario_do_sistema.dart';
import 'package:kairos/features/roteiros/domain/calendario_do_aparelho.dart';

import '../../../apoio/roteiros.dart';
import '../../../apoio/viagens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('add_2_calendar');
  final mensageiro =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    mensageiro.setMockMethodCallHandler(canal, null);
    debugDefaultTargetPlatformOverride = null;
  });

  final roteiro = marcado('1', emSaoPaulo(2026, 12, 31, 23, 30), [
    enseada,
    lugarAberto('bar', Categoria.bar),
  ], ficticio: false);

  Future<(Result<bool>, List<MethodCall>)> abrir(
    TargetPlatform plataforma,
    Object? Function() resposta, {
    String versao = '',
  }) async {
    debugDefaultTargetPlatformOverride = plataforma;
    final pedidos = <MethodCall>[];
    mensageiro.setMockMethodCallHandler(canal, (pedido) async {
      pedidos.add(pedido);
      return resposta();
    });
    final r = await CalendarioDoSistema(versao: versao)
        .abrir(EventoDeCalendario.daParada(roteiro, roteiro.paradas.first));
    return (r, pedidos);
  }

  test('leva horário, nome, endereço e o nome do roteiro', () async {
    final (r, pedidos) = await abrir(TargetPlatform.android, () => true);
    expect((r as Ok<bool>).valor, isTrue);
    final dados = pedidos.single.arguments as Map;
    expect(dados['title'], 'Bar da Enseada');
    expect(dados['location'], 'Praia de Botafogo');
    expect(dados['desc'], 'Roteiro do Kairos: Bar');
    expect(
      dados['startDate'],
      emSaoPaulo(2026, 12, 31, 23, 30).millisecondsSinceEpoch,
    );
    // Passa da meia-noite
    expect(
      dados['endDate'],
      emSaoPaulo(2027, 1, 1, 0, 30).millisecondsSinceEpoch,
    );
    expect(dados['allDay'], isFalse);
  });

  test(
    'sem app de calendário, ou com defeito nele, falha com mensagem',
    () async {
      final (sem, _) = await abrir(TargetPlatform.android, () => false);
      expect((sem as Erro<bool>).falha.mensagem, contains('app de calendário'));
      final (quebrou, _) = await abrir(
        TargetPlatform.android,
        () => throw PlatformException(code: 'x'),
      );
      expect(quebrou, isA<Erro<bool>>());
    },
  );

  test('no iOS 17, cancelar não é falha', () async {
    final (r, _) = await abrir(
      TargetPlatform.iOS,
      () => false,
      versao: 'Version 17.2 (Build 21C52)',
    );
    expect((r as Ok<bool>).valor, isFalse);
  });

  test('no iOS antigo, recusa em vez de pedir acesso à agenda', () async {
    final (r, pedidos) = await abrir(
      TargetPlatform.iOS,
      () => true,
      versao: 'Version 16.4 (Build 20E247)',
    );
    expect((r as Erro<bool>).falha.mensagem, contains('iOS 17'));
    expect(pedidos, isEmpty);
  });
}
