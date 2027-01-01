import 'package:server/core/relogio.dart';

class RelogioParado implements Relogio {
  DateTime hora = DateTime.utc(2027, 1, 1, 12);

  @override
  DateTime agora() => hora;
}
