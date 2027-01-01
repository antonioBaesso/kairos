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

Response respostaErro(int status, String mensagem, {String? codigo}) =>
    respostaJson(status, {'erro': mensagem, 'codigo': ?codigo});

Response respostaFalha(Falha falha) => respostaErro(
  switch (falha) {
    PedidoInvalido() => 400,
    NaoReconhecido() || ContaExcluida() => 401,
    Proibido() || EmailNaoConfirmado() || SenhaNecessaria() => 403,
    NaoEncontrado() => 404,
    Conflito() => 409,
    FonteIndisponivel() ||
    AssistenteIndisponivel() ||
    ContasIndisponiveis() ||
    ComentariosIndisponiveis() => 503,
  },
  falha.mensagem,
  // Para o app saber o que oferecer à pessoa
  codigo: switch (falha) {
    EmailNaoConfirmado() => 'email_nao_confirmado',
    SenhaNecessaria() => 'senha_necessaria',
    ContaExcluida() => 'conta_excluida',
    _ => null,
  },
);

/// Registra método, caminho, status e duração. A consulta fica de fora porque
/// carrega a coordenada do usuário; do erro, só o tipo.
///
/// Numa rota, `<nome>` vale por qualquer trecho, que também não é registrado.
/// O que não está em [rotas] pode trazer qualquer coisa, até coordenada, e por
/// isso também não é registrado.
Middleware registrarPedidos(Registrar registrar, {required Set<String> rotas}) {
  final modelos = {
    for (final r in rotas)
      RegExp('^${r.replaceAll(RegExp('<[a-z]+>'), '[^/]+')}\$'): r,
  };
  String nomear(String pedida) {
    for (final MapEntry(key: modelo, value: rota) in modelos.entries) {
      if (modelo.hasMatch(pedida)) return rota;
    }
    return '(rota desconhecida)';
  }

  return (proximo) => (pedido) async {
    final tempo = Stopwatch()..start();
    final rota = nomear('${pedido.method} /${pedido.url.path}');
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
}

/// Atende cada pedido na língua que ele aceita.
Handler naLinguaDoPedido(Handler proximo) =>
    (pedido) => comIdioma(
      Idioma.ler(pedido.headers['accept-language']),
      () => proximo(pedido),
    );

/// De que rede veio o pedido, para os limites. Em IPv6 cada pessoa tem uma rede
/// /64 inteira: contar cada endereço seria não limitar. Atrás de um intermediário a conexão é sempre a dele, e o
/// endereço da pessoa vem no [cabecalho] que ele escreve.
String ipDoPedido(Request pedido, String? cabecalho) {
  final informado = cabecalho == null
      ? null
      : InternetAddress.tryParse(pedido.headers[cabecalho]?.trim() ?? '');
  if (informado != null) return _rede(informado);
  final conexao = pedido.context['shelf.io.connection_info'];
  return conexao is HttpConnectionInfo
      ? _rede(conexao.remoteAddress)
      : 'desconhecido';
}

String _rede(InternetAddress ip) {
  final bytes = ip.rawAddress;
  if (bytes.length != 16) return ip.address;
  // ::ffff:a.b.c.d é um IPv4
  final ipv4 =
      bytes.take(10).every((b) => b == 0) &&
      bytes[10] == 255 &&
      bytes[11] == 255;
  return ipv4
      ? bytes.skip(12).join('.')
      : [for (final b in bytes.take(8)) b.toRadixString(16).padLeft(2, '0')]
            .join();
}

/// Conta os pedidos de cada um por janela de tempo, só na memória.
final class Limitador {
  Limitador(
    this._relogio, {
    required this.maximo,
    this.janela = const Duration(minutes: 1),
  });

  final Relogio _relogio;
  final int maximo;
  final Duration janela;
  final _contagens = <String, ({DateTime inicio, int total})>{};

  /// Nulo se ainda cabe; senão, quanto falta para caber.
  Duration? contar(String quem) {
    final agora = _relogio.agora();
    _contagens.removeWhere((_, c) => agora.difference(c.inicio) >= janela);
    final atual = _contagens[quem] ?? (inicio: agora, total: 0);
    if (atual.total >= maximo) return janela - agora.difference(atual.inicio);
    _contagens[quem] = (inicio: atual.inicio, total: atual.total + 1);
    return null;
  }
}

Response respostaDemais(Duration falta) => respostaErro(
  429,
  'muitos pedidos; tente de novo em instantes',
).change(headers: {'retry-after': '${(falta.inMilliseconds / 1000).ceil()}'});

/// Limita os pedidos de cada IP por janela de tempo. Quem passa recebe 429 ou,
/// se houver, a resposta de [aoPassar].
Middleware limitarPorIp({
  required Relogio relogio,
  String? cabecalhoIp,
  Response Function()? aoPassar,
  int maximo = 60,
  Duration janela = const Duration(minutes: 1),
}) {
  final limitador = Limitador(relogio, maximo: maximo, janela: janela);
  return (proximo) => (pedido) {
    final falta = limitador.contar(ipDoPedido(pedido, cabecalhoIp));
    return falta == null
        ? proximo(pedido)
        : aoPassar?.call() ?? respostaDemais(falta);
  };
}
