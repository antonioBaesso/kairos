import '../core/idioma.dart';
import '../core/texto.dart';
import '../domain/planejador.dart';

const _emIngles = 'How do you like to get around?';
const _emPortugues = 'Como você prefere se deslocar?';

/// Feita pelo código, e não pelo modelo, quando o roteiro depende dela.
String get perguntaDoTransporte => tr(_emIngles, _emPortugues);

/// Na ordem de [Transporte.values].
List<String> get opcoesDeTransporte => [
  for (final t in Transporte.values)
    switch (t) {
      Transporte.publico => tr('Public transport', 'Transporte público'),
      Transporte.carro => tr('Car', 'Carro'),
      Transporte.aPe => tr('On foot', 'A pé'),
    },
];

/// O pedido que esperava [p], quando [p] só responde à pergunta do transporte.
/// Nulo nos outros casos. Sozinha, a resposta parecia assunto novo ao modelo,
/// que dizia "entendido" e esquecia o roteiro.
PedidoDePlano? pedidoQueEsperava(PedidoDePlano p) {
  if (p.conversa case [
    ...final antes,
    (daPessoa: true, texto: final pedido),
    (daPessoa: false, texto: _emIngles || _emPortugues),
  ]) {
    final transporte = _ler(p.mensagem);
    if (transporte == null) return null;
    return PedidoDePlano(
      mensagem: pedido,
      centro: p.centro,
      momento: p.momento,
      conversa: antes,
      gostos: p.gostos,
      transporte: transporte,
      temRoteiro: p.temRoteiro,
      adultos: p.adultos,
      favoritos: p.favoritos,
    );
  }
  return null;
}

/// Só respostas curtas: quem diz mais do que isso pode estar mudando o pedido.
Transporte? _ler(String mensagem) {
  final dito = simplificar(mensagem);
  for (final MapEntry(key: transporte, value: formas) in _formas.entries) {
    if (formas.hasMatch(dito)) return transporte;
  }
  return null;
}

final _formas = {
  Transporte.publico: _forma(
    'transporte publico|publico|onibus|metro|trem|'
    'public transport|public transit|transit|bus|subway|train',
  ),
  Transporte.carro: _forma('carro|uber|taxi|car|cab'),
  Transporte.aPe: _forma('a pe|pe|andando|caminhando|on foot|foot|walking'),
};

RegExp _forma(String nomes) =>
    RegExp('^(?:(?:eu )?(?:vou|prefiro) )?(?:(?:de|by) )?(?:$nomes)\$');
