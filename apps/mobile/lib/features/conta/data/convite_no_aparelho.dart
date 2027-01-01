import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/convite.dart';

final class ConviteNoAparelho implements RepositorioConvite {
  const ConviteNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _recusado = 'convite_de_conta_recusado';

  @override
  Future<bool> recusado() async {
    try {
      return await _preferencias.getBool(_recusado) ?? false;
    } on PlatformException {
      return true;
    }
  }

  @override
  Future<void> recusar() async {
    try {
      await _preferencias.setBool(_recusado, true);
    } on PlatformException {
      // O convite volta na próxima abertura, e ela pode recusar de novo
    }
  }
}
