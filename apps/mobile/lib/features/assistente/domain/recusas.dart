import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';

import 'tema.dart';

/// Os tipos que a pessoa não quer: "sem restaurante", "nada de bar ou balada".
Set<Tema> recusados(String frase) => {
  for (final trecho in _sem(frase).allMatches(simplificar(frase)))
    // Um por vez: "restaurante ou sushi" são dois, "comida japonesa" é um
    for (final parte in trecho.namedGroup('tipos')!.split(_separador))
      ...Tema.citadosEm(parte),
};

/// A frase, simplificada, sem os trechos em que ela recusa um tipo de lugar.
String semOsRecusados(String frase) =>
    simplificar(frase).replaceAll(_sem(frase), ', ');

/// "Mas eu pedi sem restaurante": só recusa, sem pedir outra coisa.
bool soRecusa(String frase) =>
    recusados(frase).isNotEmpty &&
    semOsRecusados(frase).replaceAll(_enchimento, '').trim().isEmpty;

/// Em português, "no" quer dizer "em": "me surpreenda no bar".
RegExp _sem(String frase) =>
    idiomaAtual == Idioma.ingles ||
        RegExp(r'\bsur?prise\b').hasMatch(simplificar(frase))
    ? _semEmIngles
    : _semEmPortugues;

final _semEmPortugues = RegExp(_padrao(_nega));
final _semEmIngles = RegExp(_padrao('$_nega|no|not'));

String _padrao(String nega) =>
    '\\b(?:$nega)(?: (?:$_ligacoes))* '
    '(?<tipos>(?:$_tipos)(?:$_entre(?:$_tipos))*)';

/// "Pelo menos um bar" e "mais ou menos" não recusam nada.
const _nega =
    r'sem|nada de|nao|(?<!\b(?:ou|pelo|ao) )menos|exceto|tirando|evit\w*|'
    r"without|except|avoid|(?:don|doesn|isn)['’]?t|nor";

const _ligacoes =
    'quero|queria|gosto|seja|sejam|pode|ser|ter|tenha|inclua|coloque|ponha|'
    'ir|em|a|ao|de|o|os|as|um|uma|nenhum|nenhuma|qualquer|outro|outra|mais|'
    'want|like|go|to|be|include|any|an|the|another|more';

const _entre = r'(?:,? (?:(?:e|ou|nem|and|or|nor|de|em|um|uma|any|an|a) )*)';

final _separador = RegExp(',| (?:e|ou|nem|and|or|nor) ');

final _tipos = [for (final t in Tema.values) '\\b(?:${t.palavras.pattern})']
    .join('|');

final _enchimento = RegExp(
  r'\b(?:mas|eu|te|pedi|falei|disse|quero|queria|outr[ao]|um|uma|agora|entao|'
  r'de novo|por favor|lugar|algo|que|but|i|said|asked|for|something|please|'
  r'again|now)\b|[,.!?]',
);
