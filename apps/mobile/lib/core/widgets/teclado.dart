import 'package:flutter/widgets.dart';

/// Se o teclado está aberto e deixa pouco espaço, como com a tela deitada.
bool poucaAlturaAcimaDoTeclado(BuildContext context) {
  final teclado = MediaQuery.viewInsetsOf(context).bottom;
  return teclado > 0 && MediaQuery.sizeOf(context).height - teclado < 360;
}
