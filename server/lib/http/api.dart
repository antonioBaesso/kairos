import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../application/acompanhar_pontos.dart';
import '../application/buscar_pontos.dart';
import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import 'consulta_pontos.dart';
import 'intermediarios.dart';
import 'json_pontos.dart';
import 'pontos_ao_vivo.dart';

Handler criarApi({
  required BuscarPontos buscarPontos,
  required AcompanharPontos acompanharPontos,
  required Relogio relogio,
  required Registrar registrar,
  int pedidosPorMinuto = 60,
  int transmissoesAbertas = 500,
}) {
  final aoVivo = PontosAoVivo(
    buscarPontos: buscarPontos,
    acompanharPontos: acompanharPontos,
    registrar: registrar,
    maximo: transmissoesAbertas,
  );
  final v1 = Router(notFoundHandler: _naoEncontrado)
    ..get('/pontos', (Request pedido) async {
      switch (ConsultaPontos.ler(pedido.url.queryParameters)) {
        case Erro(:final falha):
          return respostaFalha(falha);
        case Ok(valor: final consulta):
          return switch (await buscarPontos(
            consulta.area,
            consulta.categorias,
          )) {
            Ok(:final valor) => respostaJson(200, pontosParaJson(valor)),
            Erro(:final falha) => respostaFalha(falha),
          };
      }
    })
    ..get('/pontos/stream', aoVivo.call);

  // /health fica fora do limite para não derrubar a verificação do servidor
  final rotas = Router(notFoundHandler: _naoEncontrado)
    ..get('/health', (Request _) => respostaJson(200, {'status': 'ok'}))
    ..mount(
      '/v1/',
      const Pipeline()
          .addMiddleware(
            limitarPorIp(relogio: relogio, maximo: pedidosPorMinuto),
          )
          .addHandler(v1.call),
    );
  return const Pipeline()
      .addMiddleware(
        registrarPedidos(
          registrar,
          rotas: {'GET /health', 'GET /v1/pontos', 'GET /v1/pontos/stream'},
        ),
      )
      .addHandler(rotas.call);
}

Response _naoEncontrado(Request _) =>
    respostaErro(404, 'endereço não encontrado');
