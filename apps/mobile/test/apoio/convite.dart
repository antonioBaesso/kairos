import 'dart:async';

import 'package:kairos/features/conta/domain/convite.dart';

final class ConviteFalso implements RepositorioConvite {
  ConviteFalso({this.recusou = false});

  bool recusou;

  /// Segura a resposta até completar: o convite chega tarde.
  Completer<void>? espera;

  @override
  Future<bool> recusado() async {
    await espera?.future;
    return recusou;
  }

  @override
  Future<void> recusar() async => recusou = true;
}
