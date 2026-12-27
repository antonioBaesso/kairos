import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:riverpod/riverpod.dart';

import '../apoio/falsos.dart';

void main() {
  test('muda na virada do minuto e para com o app escondido', () {
    fakeAsync((async) {
      final inicio = DateTime.utc(2026, 12, 27, 23, 30, 40);
      final container = ProviderContainer(
        overrides: [
          relogioProvider.overrideWithValue(
            RelogioDoTeste(inicio, () => async.elapsed),
          ),
        ],
      )..listen(agoraProvider, (_, _) {});
      DateTime agora() => container.read(agoraProvider);

      async.elapse(const Duration(seconds: 19));
      expect(agora(), inicio);
      async.elapse(const Duration(seconds: 1));
      expect(agora().minute, 31);
      async.elapse(const Duration(minutes: 1));
      expect(agora().minute, 32);

      final visivel = container.read(appVisivelProvider.notifier)..sumiu();
      container.read(agoraProvider);
      async.elapse(Duration.zero);
      expect(async.pendingTimers, isEmpty);
      async.elapse(const Duration(minutes: 5));
      visivel.apareceu();
      expect(agora().minute, 37);

      container.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });
}
