import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Fonte da hora atual. Entra por injeção para que os testes controlem o tempo.
abstract interface class Relogio {
  DateTime agora();
}

final class RelogioSistema implements Relogio {
  const RelogioSistema();

  @override
  DateTime agora() => DateTime.now();
}

final relogioProvider = Provider<Relogio>((ref) => const RelogioSistema());
