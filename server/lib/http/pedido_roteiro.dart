import 'package:shelf/shelf.dart';

import '../application/buscar_pontos.dart';
import '../core/result.dart';
import '../domain/planejador.dart';
import 'corpo_json.dart';
import 'json_pontos.dart';

const _falas = 8;
const _gostos = 30;

/// Corpo de `POST /v1/roteiro`, já validado.
Future<Result<PedidoDePlano>> lerPedidoDePlano(Request pedido) async {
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
  final gostos = json['gostos'];
  if (gostos is! List ||
      gostos.length > _gostos ||
      gostos.any((g) => g is! String || g.length > 80)) {
    return invalido('gostos deve ter até $_gostos textos de 80 caracteres');
  }
  final conversa = _conversa(json['conversa']);
  if (conversa == null) {
    return invalido('conversa deve ter até $_falas falas, com "de" e "texto"');
  }
  final transporte = Transporte.ler(json['transporte']);
  if (json['transporte'] != null && transporte == null) {
    return invalido('transporte aceita: publico, carro, a_pe');
  }
  return Ok(
    PedidoDePlano(
      mensagem: base.mensagem,
      centro: base.centro,
      momento: base.momento,
      conversa: conversa,
      gostos: gostos.cast<String>(),
      transporte: transporte,
      temRoteiro: json['temRoteiro'] == true,
      adultos: json['adultos'] == true,
    ),
  );
}

List<FalaAnterior>? _conversa(Object? json) {
  if (json is! List || json.length > _falas) return null;
  final falas = <FalaAnterior>[];
  for (final f in json) {
    if (f case {'de': final String de, 'texto': final String texto}
        when texto.length <= 600 && (de == 'pessoa' || de == 'assistente')) {
      falas.add((daPessoa: de == 'pessoa', texto: texto));
    } else {
      return null;
    }
  }
  return falas;
}

Map<String, Object?> planoParaJson(Plano p) => {
  'modo': p.acao.name,
  'texto': p.texto,
  'opcoes': p.opcoes,
  'paradas': [
    for (final x in p.paradas)
      {
        'lugar': pontoParaJson(
          PontoAgora(x.ponto, aberto: x.ponto.horario?.abertoEm(x.chegada)),
        ),
        'chegada': x.chegada.toIso8601String(),
        'saida': x.saida.toIso8601String(),
        'motivo': x.motivo,
        'trajeto': _trajeto(x.trajeto),
      },
  ],
  'volta': switch (p.volta) {
    null => null,
    final v => _trajeto(v),
  },
  'aprendido': [
    for (final a in p.aprendidos) {'texto': a.texto, 'sensivel': a.sensivel},
  ],
  'transporte': p.transporte?.codigo,
};

Map<String, Object?> _trajeto(Trajeto t) => {
  'modo': t.modo.codigo,
  'saida': t.saida.toUtc().toIso8601String(),
  'chegada': t.chegada.toUtc().toIso8601String(),
  'linhas': t.linhas,
  'estimado': t.estimado,
};
