import 'package:http/http.dart' as http;
import 'package:server/application/juntar_fontes.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/data/fonte_com_cache.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/fonte_ticketmaster.dart';
import 'package:server/data/fotos_dos_sites.dart';
import 'package:server/domain/fonte_pontos.dart';

/// Lugares fictícios só quando pedidos; senão, as fontes reais. Sem [sites],
/// as fotos dos sites oficiais ficam desligadas.
FontePontos criarFonte(
  Map<String, String> ambiente,
  http.Client cliente,
  Relogio relogio,
  Registrar registrar, {
  http.Client? sites,
}) {
  if (ambiente['DEMO'] == 'true') return FonteDemonstracao(relogio);
  final chave = ambiente['TICKETMASTER_API_KEY']?.trim() ?? '';
  final doMapa = FonteComCache(
    FonteOpenStreetMap(
      cliente: cliente,
      relogio: relogio,
      registrar: registrar,
    ),
    relogio,
  );
  return JuntarFontes([
    if (sites == null)
      doMapa
    else
      FotosDosSites(
        doMapa,
        cliente: sites,
        relogio: relogio,
        registrar: registrar,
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
