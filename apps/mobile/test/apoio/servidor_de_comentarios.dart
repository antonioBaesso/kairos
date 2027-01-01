import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/data/comentarios_servidor.dart';
import 'package:kairos/features/comentarios/data/credencial.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/comentarios/domain/conta_de_quem_comenta.dart';

import 'falsos.dart';

final class CofreFalso implements CofreDaCredencial {
  String? dentro;
  bool quebrado = false;
  bool cheio = false;

  @override
  Future<Result<String?>> ler() async => quebrado
      ? const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr))
      : Ok(dentro);

  @override
  Future<bool> guardar(String credencial) async {
    if (cheio) return false;
    dentro = credencial;
    return true;
  }

  @override
  Future<void> apagar() async => dentro = null;
}

/// Cada pedido de token renovado traz outro.
final class ContaFalsa implements ContaDeQuemComenta {
  MotivoSemComentario? motivo;
  bool dentro = true;
  int renovados = 0;

  @override
  Future<Result<String>?> token({bool novo = false}) async {
    if (!dentro) return null;
    if (motivo case final motivo?) return Erro(FalhaComentarios(motivo));
    if (novo) renovados++;
    return Ok('conta$renovados');
  }

  @override
  Future<void> recusada() async => dentro = false;
}

final comentarioNoJson = {
  'id': 'c1',
  'apelido': 'Ana',
  'texto': 'Ótimo 🌙',
  'criadoEm': '2026-12-27T20:00:00.000Z',
  'editadoEm': null,
  'meu': true,
  'oculto': false,
};
const textoPublico = (apelido: 'Ana', texto: 'Ótimo 🌙');

http.Response resposta(Object? corpo, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);

MotivoSemComentario motivo(Result<Object?> r) =>
    ((r as Erro).falha as FalhaComentarios).motivo;

/// O repositório de verdade, com um servidor e um cofre de mentira.
final class ServidorDeComentarios {
  CofreFalso cofre = CofreFalso();
  final pedidos = <http.Request>[];
  int novas = 0;

  ComentariosServidor abrir(
    http.Response Function(http.Request) responder, {
    String api = 'https://api.exemplo.com/kairos',
    ContaDeQuemComenta conta = const NinguemNaConta(),
  }) => ComentariosServidor(
    MockClient((p) async {
      pedidos.add(p);
      return p.url.path.endsWith('/v1/aparelhos')
          ? http.Response(jsonEncode({'credencial': 'segredo${++novas}'}), 201)
          : responder(p);
    }),
    Uri.parse(api),
    cofre,
    RelogioParado(noiteDeDomingo),
    conta,
  );
}
