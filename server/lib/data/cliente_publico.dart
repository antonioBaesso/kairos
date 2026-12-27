import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// Cliente para endereços escritos por terceiros: só alcança a internet
/// aberta, nunca a rede do servidor, nem por redirecionamento.
http.Client criarClientePublico() => IOClient(
  HttpClient()
    ..connectionTimeout = const Duration(seconds: 5)
    ..findProxy = ((_) => 'DIRECT')
    ..connectionFactory = (uri, _, _) async {
      if (uri.port != 80 && uri.port != 443) {
        throw const SocketException('porta não permitida');
      }
      // Conecta ao endereço conferido: o nome poderia mudar de um para outro
      final ip = (await InternetAddress.lookup(uri.host))
          .where(enderecoPublico)
          .firstOrNull;
      if (ip == null) throw const SocketException('endereço não permitido');
      final tarefa = await Socket.startConnect(ip, uri.port);
      if (!uri.isScheme('https')) return tarefa;
      return ConnectionTask.fromSocket(
        tarefa.socket.then((s) => SecureSocket.secure(s, host: uri.host)),
        tarefa.cancel,
      );
    },
);

/// Falso para a própria máquina, redes locais e faixas reservadas.
bool enderecoPublico(InternetAddress ip) {
  final b = ip.rawAddress;
  if (ip.type == InternetAddressType.IPv4) {
    return switch ((b[0], b[1])) {
      (0 || 10 || 127, _) => false,
      (100, >= 64 && < 128) => false,
      (169, 254) => false,
      (172, >= 16 && < 32) => false,
      (192, 168) => false,
      (192, 0) => b[2] != 0 && b[2] != 2,
      (198, 18 || 19) => false,
      (>= 224, _) => false,
      _ => true,
    };
  }
  // Só a faixa global, sem as que embutem um endereço IPv4
  final global = b[0] & 0xe0 == 0x20;
  final tunel =
      b[0] == 0x20 && (b[1] == 0x02 || b[1] == 0x01 && b[2] == 0 && b[3] == 0);
  return global && !tunel;
}
