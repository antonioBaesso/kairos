import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/data/cliente_identificado.dart';
import 'package:server/data/cliente_publico.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf_io.dart' as io;

import 'assistente.dart';
import 'fontes.dart';
import 'roteiro.dart';

Future<void> main() async {
  final porta = int.tryParse(Platform.environment['PORT'] ?? '8080');
  if (porta == null || porta < 0 || porta > 65535) {
    stderr.writeln('PORT deve ser um número de 0 a 65535');
    exitCode = 64;
    return;
  }
  const relogio = RelogioSistema();
  final contato = Platform.environment['CONTATO']?.trim() ?? '';
  final direto = http.Client();
  final identificado = ClienteIdentificado.criar(direto, contato);
  if (contato.isNotEmpty && identificado == null) {
    registrarNaSaida('CONTATO ignorado: use um endereço web ou um e-mail');
  }
  final cliente = identificado ?? direto;
  final fonte = criarFonte(
    Platform.environment,
    cliente,
    relogio,
    registrarNaSaida,
    sites: Platform.environment['FOTOS_DOS_SITES'] == 'true'
        ? criarClientePublico()
        : null,
  );
  final buscarPontos = BuscarPontos(fonte: fonte, relogio: relogio);
  final assistente = criarAssistente(
    Platform.environment,
    cliente,
    registrarNaSaida,
  );
  final planejar = criarPlanejar(
    Platform.environment,
    cliente,
    registrarNaSaida,
  );
  final cabecalhoIp = Platform.environment['CABECALHO_IP']?.trim() ?? '';
  final api = criarApi(
    buscarPontos: buscarPontos,
    acompanharPontos: AcompanharPontos(buscarPontos),
    perguntar: Perguntar(buscarPontos: buscarPontos, assistente: assistente),
    relogio: relogio,
    registrar: registrarNaSaida,
    planejar: planejar,
    cabecalhoIp: cabecalhoIp.isEmpty ? null : cabecalhoIp,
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
    registrarNaSaida(
      planejar == null
          ? 'Chatbot de roteiros desligado: sem GROQ_API_KEY'
          : 'Chatbot de roteiros ligado',
    );
  } on SocketException catch (e) {
    stderr.writeln('Não foi possível usar a porta $porta: ${e.message}');
    exitCode = 69;
  }
}
