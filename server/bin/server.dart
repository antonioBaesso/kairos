import 'dart:io';

import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/core/log.dart';
import 'package:server/core/relogio.dart';
import 'package:server/data/fonte_demonstracao.dart';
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
  const buscarPontos = BuscarPontos(
    fonte: FonteDemonstracao(relogio),
    relogio: relogio,
  );
  final api = criarApi(
    buscarPontos: buscarPontos,
    acompanharPontos: const AcompanharPontos(buscarPontos),
    relogio: relogio,
    registrar: registrarNaSaida,
  );
  try {
    final servidor = await io.serve(api, InternetAddress.anyIPv4, porta);
    registrarNaSaida('Kairos ouvindo na porta ${servidor.port}');
  } on SocketException catch (e) {
    stderr.writeln('Não foi possível usar a porta $porta: ${e.message}');
    exitCode = 69;
  }
}
