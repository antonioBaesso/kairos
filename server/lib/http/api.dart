import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../application/acompanhar_pontos.dart';
import '../application/buscar_pontos.dart';
import '../application/perguntar.dart';
import '../application/planejar.dart';
import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import 'comentarios.dart';
import 'consulta_pontos.dart';
import 'intermediarios.dart';
import 'json_pontos.dart';
import 'pedido_assistente.dart';
import 'pedido_roteiro.dart';
import 'pontos_ao_vivo.dart';

Handler criarApi({
  required BuscarPontos buscarPontos,
  required AcompanharPontos acompanharPontos,
  required Perguntar perguntar,
  required Relogio relogio,
  required Registrar registrar,
  Planejar? planejar,
  ServicoDeComentarios? comentarios,
  int pedidosPorMinuto = 60,
  int perguntasPorMinuto = 10,
  int roteirosPorDia = 20,
  int transmissoesAbertas = 500,
  String? cabecalhoIp,
}) {
  final aoVivo = PontosAoVivo(
    buscarPontos: buscarPontos,
    acompanharPontos: acompanharPontos,
    registrar: registrar,
    maximo: transmissoesAbertas,
  );
  // Cada pergunta gasta a cota do modelo, por isso o limite é menor
  final limitarPerguntas = limitarPorIp(
    relogio: relogio,
    cabecalhoIp: cabecalhoIp,
    maximo: perguntasPorMinuto,
  );
  // A cota gratuita é de todos: ninguém a gasta sozinho
  final limitarRoteiros = limitarPorIp(
    relogio: relogio,
    cabecalhoIp: cabecalhoIp,
    maximo: roteirosPorDia,
    janela: const Duration(days: 1),
    aoPassar: () => respostaJson(200, {'modo': 'basico'}),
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
            alemDe: consulta.alemDe,
          )) {
            Ok(:final valor) => respostaJson(200, pontosParaJson(valor)),
            Erro(:final falha) => respostaFalha(falha),
          };
      }
    })
    ..get('/pontos/stream', aoVivo.call)
    ..post(
      '/assistente',
      limitarPerguntas((pedido) => _responder(pedido, perguntar)),
    )
    ..post(
      '/roteiro',
      limitarPerguntas(
        limitarRoteiros((pedido) => _planejar(pedido, planejar)),
      ),
    );

  RotasDeComentarios(
    comentarios,
    relogio: relogio,
    cabecalhoIp: cabecalhoIp,
  ).ligar(v1);

  // /health fica fora do limite para não derrubar a verificação do servidor
  final rotas = Router(notFoundHandler: _naoEncontrado)
    ..get('/health', (Request _) => respostaJson(200, {'status': 'ok'}))
    ..mount(
      '/v1/',
      const Pipeline()
          .addMiddleware(
            limitarPorIp(
              relogio: relogio,
              cabecalhoIp: cabecalhoIp,
              maximo: pedidosPorMinuto,
            ),
          )
          .addHandler(v1.call),
    );
  return const Pipeline()
      .addMiddleware(
        registrarPedidos(
          registrar,
          rotas: {
            'GET /health',
            'GET /v1/pontos',
            'GET /v1/pontos/stream',
            'POST /v1/assistente',
            'POST /v1/roteiro',
            ...RotasDeComentarios.rotas,
          },
        ),
      )
      .addMiddleware(naLinguaDoPedido)
      .addHandler(rotas.call);
}

Future<Response> _responder(Request pedido, Perguntar perguntar) async {
  switch (await PedidoAssistente.ler(pedido)) {
    case Erro(:final falha):
      return respostaFalha(falha);
    case Ok(valor: final p):
      final resultado = await perguntar(
        mensagem: p.mensagem,
        area: p.area,
        momento: p.momento,
        ids: p.ids,
      );
      return switch (resultado) {
        Erro(:final falha) => respostaFalha(falha),
        Ok(valor: null) => respostaJson(200, {'modo': 'basico'}),
        Ok(:final valor?) => respostaJson(200, {
          'modo': 'ia',
          'texto': valor.texto,
          'sugestoes': [
            for (final s in valor.sugestoes) {'id': s.id, 'motivo': s.motivo},
          ],
        }),
      };
  }
}

Future<Response> _planejar(Request pedido, Planejar? planejar) async {
  switch (await lerPedidoDePlano(pedido)) {
    case Erro(:final falha):
      return respostaFalha(falha);
    case Ok(:final valor):
      return switch (await planejar?.call(valor) ?? const Ok(null)) {
        Erro(:final falha) => respostaFalha(falha),
        Ok(valor: null) => respostaJson(200, {'modo': 'basico'}),
        Ok(valor: final plano?) => respostaJson(200, planoParaJson(plano)),
      };
  }
}

Response _naoEncontrado(Request _) =>
    respostaErro(404, 'endereço não encontrado');
