import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';

import 'tema.dart';

/// Os tipos que a pessoa não quer: "sem restaurante", "bar não".
Set<Tema> recusados(String frase) => _tiposDe(_sem(frase), simplificar(frase));

/// A frase, simplificada, sem os trechos em que ela recusa um tipo de lugar.
String semOsRecusados(String frase) =>
    simplificar(frase).replaceAll(_sem(frase), ', ');

/// Os tipos recusados no que a pessoa escreveu, em ordem. Cada recusa vale até
/// ela pedir o tipo: "acabei de jantar" não pede restaurante.
Set<Tema> semNaConversa(Iterable<String> frases) {
  final sem = <Tema>{};
  for (final frase in frases) {
    final pedidos = _tiposDe(_pede, semOsRecusados(frase));
    sem.removeAll(pedidos);
    // Quem pede comida japonesa aceita restaurante
    if (pedidos.any((t) => t.cozinha)) sem.remove(Tema.restaurante);
    sem.addAll(recusados(frase));
  }
  return sem;
}

/// "Mas eu pedi sem restaurante": só recusa, sem pedir outra coisa.
bool soRecusa(String frase) =>
    recusados(frase).isNotEmpty &&
    semOsRecusados(frase).replaceAll(_enchimento, '').trim().isEmpty;

Set<Tema> _tiposDe(RegExp padrao, String texto) => {
  for (final trecho in padrao.allMatches(texto))
    // Um por vez: "restaurante ou sushi" são dois, "comida japonesa" é um
    for (final parte
        in (trecho.namedGroup('tipos') ?? trecho.namedGroup('antes')!).split(
          _separador,
        ))
      ...Tema.citadosEm(parte),
};

/// Em português, "no" quer dizer "em": "me surpreenda no bar".
RegExp _sem(String frase) =>
    idiomaAtual == Idioma.ingles ||
        RegExp(r'\bsur?prise\b').hasMatch(simplificar(frase))
    ? _semEmIngles
    : _semEmPortugues;

final _semEmPortugues = RegExp('${_depoisDe(_nega)}|$_tipoNao');
final _semEmIngles = RegExp('${_depoisDe('$_nega|no')}|$_tipoNao');

final _pede = RegExp(
  _depoisDe(
    'com|quero|queria|pode|inclu[ai]\\w*|aceito|prefiro|que tal|por ?que nao|'
    'with|want|include|prefer|how about|why not|can',
  ),
);

/// Um destes começos, as palavras que ligam e os tipos de lugar.
String _depoisDe(String comecos) =>
    '\\b(?:$comecos)(?: (?:$_ligacoes))* '
    '(?<tipos>$_tipo(?:$_entre$_tipo)*)';

/// "Pelo menos um bar", "comer fora" e "por que não um bar?" não recusam nada.
const _nega =
    r'sem|nada|nem|(?<!\b(?:por ?que|pq) )nao|(?<!\b(?:ou|pelo|ao) )menos|'
    r'(?<!\b(?:comer|jantar|almocar) )fora|exceto|tir(?:a|e|ar|ando)|'
    r'evit\w*|odei\w*|detest\w*|chega de|'
    r'without|except|avoid|skip|hate|nothing|anything but|(?<!\bwhy )not|'
    r"(?<!\bwhy )(?:don|doesn|isn)['’]?t";

const _ligacoes =
    'quero|queria|gosto|curto|seja|sejam|pode|ser|ter|tenha|inclua|coloque|'
    'ponha|estou|to|a fim|afim|precisa|aguento|muito|mais|ir|sair|que|com|'
    'em|a|ao|de|o|os|as|um|uma|nem|nenhum|nenhuma|qualquer|outro|outra|'
    'lugar|lugares|algum|alguma|para|pra|'
    'want|like|go|be|be a|include|have|any|an|the|another|more|really|'
    'with|for|in|into|places?|of';

const _entre = r'(?:,? (?:(?:e|ou|nem|and|or|nor|de|em|um|uma|any|an|a) )*)';

final _tipo =
    '(?:${[for (final t in Tema.values) '\\b(?:${t.palavras.pattern})'].join('|')})\\b';

/// "Restaurante não", no fim ou antes de uma pausa. Com "?", é outra coisa.
final _tipoNao =
    '(?<antes>$_tipo(?: (?:(?:ou|nem|or) )?$_tipo)*) '
    r'(?:nao|excluded|nem pensar|de jeito nenhum)'
    r'(?=\s*(?:$|[,.!;])| (?:por favor|dessa|desta|hoje|ta)\b)';

final _separador = RegExp(',| (?:e|ou|nem|and|or|nor) ');

final _enchimento = RegExp(
  r'\b(?:mas|eu|te|ja|pedi|falei|disse|quero|queria|outr[ao]|um|uma|agora|'
  r'entao|hoje|de novo|d?esta vez|dessa vez|por favor|lugar|algo|que|ta|ok|'
  r'viu|but|i|said|asked|for|something|please|again|now|this time|ok)\b|'
  r'[,.!?]',
);
