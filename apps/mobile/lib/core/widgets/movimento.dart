import 'package:material_ui/material_ui.dart';

/// Verdadeiro se a pessoa pediu menos movimento. O Android avisa por um campo
/// e o iOS por outro.
bool semMovimento(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);
