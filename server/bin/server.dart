import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/juntar_fontes.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/data/assistente_anthropic.dart';
import 'package:server/data/fonte_com_cache.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/data/fonte_openstreetmap.dart';
import 'package:server/data/fonte_ticketmaster.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main() async {
  final porta = int.tryParse(Platform.environment['PORT'] ?? '8080');
  if (porta == null || porta < 0 || porta > 65535) {
    stderr.writeln('PORT deve ser um número de 0 a 65535');
    exitCode = 64;
    return;
  }
  const relogio = RelogioSistema();
  final cliente = http.Client();
  final fonte = _fonte(Platform.environment, cliente, relogio);
  final buscarPontos = BuscarPontos(fonte: fonte, relogio: relogio);
  final assistente = _assistente(Platform.environment, cliente);
  final api = criarApi(
    buscarPontos: buscarPontos,
    acompanharPontos: AcompanharPontos(buscarPontos),
    perguntar: Perguntar(buscarPontos: buscarPontos, assistente: assistente),
    relogio: relogio,
    registrar: registrarNaSaida,
  );
  try {
    final servidor = await io.serve(api, InternetAddress.anyIPv4, porta);
    registrarNaSaida('Kairos ouvindo na porta ${servidor.port}');
    registrarNaSaida(
      fonte.demonstracao
          ? 'Lugares de demonstração'
          : 'Fontes: ${fonte.atribuicoes.join(', ')}',
    );
    registrarNaSaida(
      assistente == null
          ? 'Assistente no modo básico: sem ANTHROPIC_API_KEY'
          : 'Assistente com ${assistente.modelo}',
    );
  } on SocketException catch (e) {
    stderr.writeln('Não foi possível usar a porta $porta: ${e.message}');
    exitCode = 69;
  }
}

/// Lugares fictícios só quando pedidos; senão, as fontes reais.
FontePontos _fonte(
  Map<String, String> ambiente,
  http.Client cliente,
  Relogio relogio,
) {
  if (ambiente['DEMO'] == 'true') return FonteDemonstracao(relogio);
  final chave = ambiente['TICKETMASTER_API_KEY']?.trim() ?? '';
  return JuntarFontes([
    FonteComCache(
      FonteOpenStreetMap(
        cliente: cliente,
        relogio: relogio,
        registrar: registrarNaSaida,
      ),
      relogio,
    ),
    if (chave.isNotEmpty)
      FonteComCache(
        FonteTicketmaster(
          cliente: cliente,
          chave: chave,
          relogio: relogio,
          registrar: registrarNaSaida,
        ),
        relogio,
      ),
  ]);
}

AssistenteAnthropic? _assistente(
  Map<String, String> ambiente,
  http.Client cliente,
) {
  final chave = ambiente['ANTHROPIC_API_KEY']?.trim() ?? '';
  if (chave.isEmpty) return null;
  final modelo = ambiente['CHAT_MODEL']?.trim() ?? '';
  return AssistenteAnthropic(
    cliente: cliente,
    chave: chave,
    modelo: modelo.isEmpty ? 'claude-haiku-5-5' : modelo,
    registrar: registrarNaSaida,
  );
}
