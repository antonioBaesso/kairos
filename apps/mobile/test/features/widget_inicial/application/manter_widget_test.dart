import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/widget_inicial/application/manter_widget.dart';
import 'package:kairos/features/widget_inicial/domain/tela_inicial.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

/// Cada gravação só termina quando o teste deixa.
final class _Lenta implements TelaInicial {
  final pedidas = <(String, Completer<void>)>[];

  @override
  Stream<String> get toques => const Stream.empty();

  @override
  Future<String?> abertura() async => null;

  @override
  Future<void> mostrar(String resumo) {
    final fim = Completer<void>();
    pedidas.add((resumo, fim));
    return fim.future;
  }
}

void main() {
  test('uma gravação espera a anterior, e a última é a mais nova', () async {
    final tela = _Lenta();
    final bar = lugarAberto('a', Categoria.bar);
    final container = ProviderContainer.test(
      overrides: [
        telaInicialProvider.overrideWithValue(tela),
        relogioProvider.overrideWithValue(RelogioParado(noiteDeDomingo)),
        contextoDoWidgetProvider.overrideWithValue((
          roteiros: [
            marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]),
          ],
          filtro: const FiltroLugares(),
          demonstracao: true,
        )),
      ],
    );
    container.listen(manterWidgetProvider, (_, _) {});
    await pumpEventQueue();
    container.updateOverrides([
      telaInicialProvider.overrideWithValue(tela),
      relogioProvider.overrideWithValue(RelogioParado(noiteDeDomingo)),
      contextoDoWidgetProvider.overrideWithValue((
        roteiros: const [],
        filtro: const FiltroLugares(),
        demonstracao: true,
      )),
    ]);
    container.read(manterWidgetProvider);
    await pumpEventQueue();
    expect(tela.pedidas, hasLength(1));
    tela.pedidas.single.$2.complete();
    await pumpEventQueue();
    expect(tela.pedidas, hasLength(2));
    expect(tela.pedidas.first.$1, contains('Lugar a'));
    expect(tela.pedidas.last.$1, isNot(contains('Lugar a')));
  });
}
