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
  // A resposta que falhou no caminho fica na conversa, e a pessoa a repete
  var fim = p.conversa.length;
  while (fim > 0 &&
      p.conversa[fim - 1].daPessoa &&
      _ler(p.conversa[fim - 1].texto) != null) {
    fim--;
  }
  if (p.conversa.sublist(0, fim) case [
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

/// Nulo se há mais do que a resposta, ou mais de um transporte: a pessoa pode
/// estar mudando o pedido.
Transporte? _ler(String mensagem) {
  final ditos = <Transporte>{};
  for (final palavra in simplificar(mensagem).split(' ')) {
    if (_palavras[palavra] case final t?) {
      ditos.add(t);
    } else if (!_semPeso.contains(palavra)) {
      return null;
    }
  }
  return ditos.length == 1 ? ditos.single : null;
}

final _palavras = {
  for (final (transporte, palavras) in const [
    (
      Transporte.publico,
      'publico onibus metro trem public transit bus subway train',
    ),
    (Transporte.carro, 'carro uber taxi car cab'),
    (Transporte.aPe, 'pe andando caminhando foot walk walking'),
  ])
    for (final p in palavras.split(' ')) p: transporte,
};

final _semPeso =
    'transporte transport transportation a o e de no na meu minha eu vou ir '
            'quero prefiro pode ser por favor mesmo sim '
            'i ll d m my the by on and with going go prefer like please just'
        .split(' ')
        .toSet();
