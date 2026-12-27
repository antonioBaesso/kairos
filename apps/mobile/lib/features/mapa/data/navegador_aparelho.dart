import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/navegador.dart';

final class NavegadorAparelho implements Navegador {
  const NavegadorAparelho();

  @override
  Future<Result<void>> abrir(Uri pagina) async {
    try {
      if (await launchUrl(pagina, mode: LaunchMode.externalApplication)) {
        return const Ok(null);
      }
    } on PlatformException {
      // Sem navegador; a falha abaixo já explica
    }
    return const Erro(FalhaPagina());
  }
}
