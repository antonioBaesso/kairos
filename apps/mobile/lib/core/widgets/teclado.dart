import 'package:flutter/widgets.dart';

/// Se o teclado está aberto e deixa pouco espaço, como com a tela deitada.
bool poucaAlturaAcimaDoTeclado(BuildContext context) =>
    MediaQuery.viewInsetsOf(context).bottom > 0 && poucaAltura(context);

/// Se sobra pouca altura, com ou sem o teclado.
bool poucaAltura(BuildContext context, {double minima = 360}) =>
    MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom <
    minima;
