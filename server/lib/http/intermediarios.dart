import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';

import '../core/idioma.dart';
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

/// Atende cada pedido na língua que ele aceita.
Handler naLinguaDoPedido(Handler proximo) =>
    (pedido) => comIdioma(
      Idioma.ler(pedido.headers['accept-language']),
      () => proximo(pedido),
    );

/// Quem fez o pedido. Atrás de um intermediário a conexão é sempre a dele, e o
/// endereço da pessoa vem no [cabecalho] que ele escreve.
String ipDoPedido(Request pedido, String? cabecalho) {
  final informado = cabecalho == null
      ? null
      : InternetAddress.tryParse(pedido.headers[cabecalho]?.trim() ?? '');
  if (informado != null) return informado.address;
  final conexao = pedido.context['shelf.io.connection_info'];
  return conexao is HttpConnectionInfo
      ? conexao.remoteAddress.address
      : 'desconhecido';
}

/// Limita os pedidos de cada IP por janela de tempo. Quem passa recebe 429 ou,
/// se houver, a resposta de [aoPassar].
Middleware limitarPorIp({
  required Relogio relogio,
  String? cabecalhoIp,
  Response Function()? aoPassar,
  int maximo = 60,
  Duration janela = const Duration(minutes: 1),
}) {
  final contagens = <String, ({DateTime inicio, int total})>{};
  return (proximo) => (pedido) {
    final agora = relogio.agora();
    contagens.removeWhere((_, c) => agora.difference(c.inicio) >= janela);
    final ip = ipDoPedido(pedido, cabecalhoIp);
    final atual = contagens[ip] ?? (inicio: agora, total: 0);
    if (atual.total >= maximo) {
      if (aoPassar != null) return aoPassar();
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
