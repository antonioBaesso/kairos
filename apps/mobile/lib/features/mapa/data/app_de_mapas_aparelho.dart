import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kairos/core/result.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/ponto_interesse.dart';
import '../domain/rotas_externas.dart';

final class AppDeMapasAparelho implements AppDeMapas {
  const AppDeMapasAparelho();

  @override
  Future<Result<void>> comoChegar(PontoInteresse lugar) async {
    for (final endereco in _enderecos(lugar)) {
      try {
        if (await launchUrl(endereco, mode: LaunchMode.externalApplication)) {
          return const Ok(null);
        }
      } on PlatformException {
        // Nenhum app abre este endereço; tenta o próximo
        continue;
      }
    }
    return const Erro(FalhaRota());
  }

  /// O app de mapas da plataforma e, se faltar, o mapa no navegador.
  static List<Uri> _enderecos(PontoInteresse lugar) {
    final destino = '${lugar.local.lat},${lugar.local.lng}';
    final nome = Uri.encodeComponent(lugar.nome);
    return [
      if (defaultTargetPlatform == TargetPlatform.iOS)
        Uri.https('maps.apple.com', '/', {'daddr': destino})
      else
        Uri.parse('geo:$destino?q=$destino($nome)'),
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destino,
      }),
    ];
  }
}
