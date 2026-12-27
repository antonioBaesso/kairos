import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';

class _RelogioFixo implements Relogio {
  @override
  DateTime agora() => DateTime(2026, 12, 31, 23, 59);
}

void main() {
  test('o relógio do sistema acompanha a hora do aparelho', () {
    final antes = DateTime.now();
    final agora = const RelogioSistema().agora();
    final depois = DateTime.now();

    expect(agora.isBefore(antes), isFalse);
    expect(agora.isAfter(depois), isFalse);
  });

  test('o padrão é o do sistema e pode ser trocado por injeção', () {
    expect(
      ProviderContainer.test().read(relogioProvider),
      isA<RelogioSistema>(),
    );

    final container = ProviderContainer.test(
      overrides: [relogioProvider.overrideWithValue(_RelogioFixo())],
    );
    expect(
      container.read(relogioProvider).agora(),
      DateTime(2026, 12, 31, 23, 59),
    );
  });
}
