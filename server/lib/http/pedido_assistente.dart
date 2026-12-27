import 'package:shelf/shelf.dart';

import '../core/result.dart';
import '../domain/assistente.dart';
import '../domain/fonte_pontos.dart';
import 'consulta_pontos.dart';
import 'corpo_json.dart';

/// Corpo de `POST /v1/assistente`, já validado.
final class PedidoAssistente {
  const PedidoAssistente._({
    required this.mensagem,
    required this.area,
    required this.momento,
    required this.ids,
  });

  final String mensagem;
  final Area area;
  final Momento momento;
  final Set<String> ids;

  static const quantidadeDeIds = 200;

  static Future<Result<PedidoAssistente>> ler(Request pedido) async {
    final Map<String, Object?> json;
    switch (await lerCorpo(pedido)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        json = valor;
    }
    final Base base;
    switch (lerBase(json)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        base = valor;
    }
    final ids = json['ids'];
    if (ids is! List ||
        ids.length > quantidadeDeIds ||
        ids.any((id) => id is! String)) {
      return invalido('ids deve ser uma lista de até $quantidadeDeIds textos');
    }
    return Ok(
      PedidoAssistente._(
        mensagem: base.mensagem,
        area: Area(centro: base.centro, raioMetros: ConsultaPontos.raioPadrao),
        momento: base.momento,
        ids: ids.cast<String>().toSet(),
      ),
    );
  }
}
