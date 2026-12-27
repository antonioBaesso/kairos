import 'package:http/http.dart' as http;
import 'package:server/application/juntar_fontes.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/data/fonte_com_cache.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/fonte_ticketmaster.dart';
import 'package:server/domain/fonte_pontos.dart';

/// Lugares fictícios só quando pedidos; senão, as fontes reais.
FontePontos criarFonte(
  Map<String, String> ambiente,
  http.Client cliente,
  Relogio relogio,
  Registrar registrar,
) {
  if (ambiente['DEMO'] == 'true') return FonteDemonstracao(relogio);
  final chave = ambiente['TICKETMASTER_API_KEY']?.trim() ?? '';
  return JuntarFontes([
    FonteComCache(
      FonteOpenStreetMap(
        cliente: cliente,
        relogio: relogio,
        registrar: registrar,
      ),
      relogio,
    ),
    if (chave.isNotEmpty)
      FonteComCache(
        FonteTicketmaster(
          cliente: cliente,
          chave: chave,
          relogio: relogio,
          registrar: registrar,
        ),
        relogio,
      ),
  ]);
}
