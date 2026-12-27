abstract interface class Relogio {
  DateTime agora();
}

final class RelogioSistema implements Relogio {
  const RelogioSistema();

  @override
  DateTime agora() => DateTime.now().toUtc();
}
