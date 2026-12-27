import 'package:riverpod/riverpod.dart';

/// Se o app está na tela. Fora dela, nada de conexão nem localização.
final appVisivelProvider = NotifierProvider<AppVisivel, bool>(AppVisivel.new);

final class AppVisivel extends Notifier<bool> {
  @override
  bool build() => true;

  void apareceu() => state = true;
  void sumiu() => state = false;
}
