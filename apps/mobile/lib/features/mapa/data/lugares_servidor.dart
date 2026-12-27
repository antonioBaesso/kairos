import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:kairos/core/result.dart';

import '../domain/coordenada.dart';
import '../domain/lugares_proximos.dart';
import 'lugares_dto.dart';

const _semConexao = FalhaLugares('Sem conexão com a internet.');

/// Busca os lugares no servidor do Kairos.
final class LugaresServidor implements RepositorioLugares {
  const LugaresServidor(this._cliente, this._api);

  final http.Client _cliente;
  final Uri _api;

  static const _espera = Duration(seconds: 10);

  @override
  Future<Result<LugaresProximos>> buscar(Coordenada centro) async {
    final base = _api.path.endsWith('/') ? _api.path : '${_api.path}/';
    final endereco = _api.replace(
      path: '${base}v1/pontos',
      queryParameters: {'lat': '${centro.lat}', 'lng': '${centro.lng}'},
    );
    try {
      final r = await _cliente.get(endereco).timeout(_espera);
      return switch (r.statusCode) {
        200 => Ok(lerLugares(jsonDecode(utf8.decode(r.bodyBytes)))),
        429 => const Erro(
          FalhaLugares('Muitos pedidos seguidos. Espere um pouco.'),
        ),
        _ => const Erro(
          FalhaLugares('O serviço de lugares está fora do ar agora.'),
        ),
      };
    } on TimeoutException {
      return const Erro(FalhaLugares('A conexão demorou demais.'));
    } on http.ClientException {
      return const Erro(_semConexao);
    } on IOException {
      // Certificado recusado, por exemplo num Wi-Fi com página de entrada
      return const Erro(_semConexao);
    } on FormatException {
      return const Erro(
        FalhaLugares('O serviço de lugares respondeu algo inesperado.'),
      );
    }
  }
}
