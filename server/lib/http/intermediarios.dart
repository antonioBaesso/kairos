import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';

Response respostaJson(int status, Object? corpo) => Response(
  status,
  body: jsonEncode(corpo),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Response respostaErro(int status, String mensagem) =>
    respostaJson(status, {'erro': mensagem});

Response respostaFalha(Falha falha) => respostaErro(switch (falha) {
  PedidoInvalido() => 400,
  FonteIndisponivel() || AssistenteIndisponivel() => 503,
}, falha.mensagem);

/// Registra método, caminho, status e duração. A consulta fica de fora porque
/// carrega a coordenada do usuário; do erro, só o tipo.
///
/// O que não está em [rotas] pode trazer qualquer coisa, até coordenada, e por
/// isso também não é registrado.
Middleware registrarPedidos(
  Registrar registrar, {
  required Set<String> rotas,
}) => (proximo) {
  return (pedido) async {
    final tempo = Stopwatch()..start();
    final pedida = '${pedido.method} /${pedido.url.path}';
    final rota = rotas.contains(pedida) ? pedida : '(rota desconhecida)';
    try {
      final r = await proximo(pedido);
      registrar('$rota ${r.statusCode} ${tempo.elapsedMilliseconds}ms');
      return r;
    } on HijackException {
      rethrow;
    } catch (e) {
      registrar('$rota 500 ${e.runtimeType}');
      return respostaErro(500, 'erro interno');
    }
  };
};

/// Limita os pedidos de cada IP por janela de tempo.
Middleware limitarPorIp({
  required Relogio relogio,
  int maximo = 60,
  Duration janela = const Duration(minutes: 1),
}) {
  final contagens = <String, ({DateTime inicio, int total})>{};
  return (proximo) => (pedido) {
    final agora = relogio.agora();
    contagens.removeWhere((_, c) => agora.difference(c.inicio) >= janela);
    final conexao = pedido.context['shelf.io.connection_info'];
    final ip = conexao is HttpConnectionInfo
        ? conexao.remoteAddress.address
        : 'desconhecido';
    final atual = contagens[ip] ?? (inicio: agora, total: 0);
    if (atual.total >= maximo) {
      final resta = janela - agora.difference(atual.inicio);
      return respostaErro(
        429,
        'muitos pedidos; tente de novo em instantes',
      ).change(
        headers: {'retry-after': '${(resta.inMilliseconds / 1000).ceil()}'},
      );
    }
    contagens[ip] = (inicio: atual.inicio, total: atual.total + 1);
    return proximo(pedido);
  };
}
