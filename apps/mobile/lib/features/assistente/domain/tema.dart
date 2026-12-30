import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

/// Do que a pessoa pode gostar. O [codigo] é o que a fonte manda em
/// [PontoInteresse.temas].
enum Tema {
  teatro(
    'teatro',
    'theater',
    'teatro',
    r'teatros?|theat(er|re)s?|operas?|musica(l|is)|musicals?|bale|ballet|'
        r'espetaculos?|stand-?up',
  ),
  cinema('cinema', 'movies', 'cinema', 'cinemas?|filmes?|movies?|films?'),
  museu(
    'museu',
    'museums',
    'museus',
    'museus?|museums?|exposic(ao|oes)|exhibitions?|historia|history',
  ),
  arte('arte', 'art', 'arte', 'artes?|arts?|galerias?|galler(y|ies)'),
  mirante(
    'mirante',
    'viewpoints',
    'mirantes',
    'mirantes?|vistas?|viewpoints?|views?|por do sol|sunsets?',
  ),
  atracao(
    'atracao',
    'sightseeing',
    'pontos turísticos',
    r'pontos? turisticos?|turismo|sights?|sightseeing|landmarks?|attractions?',
  ),
  balada(
    'balada',
    'nightclubs',
    'balada',
    'baladas?|boates?|dancar|festas?|nightclubs?|clubs?|clubbing|part(y|ies)|'
        'dance|dancing',
  ),
  bar(
    'bar',
    'bars',
    'bares',
    'bar|bares|bars|botecos?|pubs?|cervejas?|beers?|drinques?|drinks?|'
        'cocktails?',
  ),
  restaurante(
    'restaurante',
    'eating out',
    'comer fora',
    'restaurantes?|restaurants?|comer|comidas?|food|eat|eating|jantar|dinner|'
        'gastronomia',
  ),
  japonesa(
    'japanese',
    'Japanese food',
    'comida japonesa',
    'sushis?|temakis?|ramen|lamen|japones(a|as|es)?|japanese',
    cozinha: true,
  ),
  italiana(
    'italian',
    'Italian food',
    'comida italiana',
    'massas?|pastas?|italian(a|o|as|os)?',
    cozinha: true,
  ),
  pizza('pizza', 'pizza', 'pizza', 'pizzas?|pizzarias?', cozinha: true),
  hamburguer(
    'burger',
    'burgers',
    'hambúrguer',
    'hamburguer(es)?|hamburguerias?|burgers?|hamburgers?',
    cozinha: true,
  ),
  churrasco(
    'steak_house',
    'barbecue',
    'churrasco',
    'churrascos?|churrascarias?|barbecue|bbq|steaks?',
    cozinha: true,
  ),
  arabe(
    'arab',
    'Arab food',
    'comida árabe',
    'arabe|arabic?|libanes(a)?|lebanese',
    cozinha: true,
  ),
  mexicana(
    'mexican',
    'Mexican food',
    'comida mexicana',
    'mexican(a|o)?|tacos?',
    cozinha: true,
  ),
  brasileira(
    'brazilian',
    'Brazilian food',
    'comida brasileira',
    'brasileir(a|o)|brazilian|feijoada',
    cozinha: true,
  );

  const Tema(
    this.codigo,
    this._ingles,
    this._portugues,
    this._palavras, {
    this.cozinha = false,
  });

  final String codigo;
  final String _ingles;
  final String _portugues;
  final String _palavras;

  /// Um tipo de comida, e não de lugar.
  final bool cozinha;

  /// Cabe em "você gosta de …".
  String get nome => tr(_ingles, _portugues);

  RegExp get palavras => _padroes[this]!;

  static final _padroes = {
    for (final t in values) t: RegExp('\\b(${t._palavras})\\b'),
  };

  static Tema? ler(String codigo) =>
      values.where((t) => t.codigo == codigo).firstOrNull;

  /// O que o lugar é, pela categoria e pelo que a fonte informou.
  static Set<Tema> doLugar(PontoInteresse l) => {
    ?switch (l.categoria) {
      Categoria.balada => balada,
      Categoria.bar => bar,
      Categoria.restaurante => restaurante,
      Categoria.cinema => cinema,
      // Diz pouco: um teatro e um mirante são pontos turísticos
      Categoria.turismo => null,
    },
    for (final codigo in l.temas) ?ler(codigo),
    // Nem todo lugar de sushi informa a cozinha, mas o nome costuma dizer
    if (l.categoria == Categoria.restaurante)
      for (final t in citadosEm(simplificar(l.nome)))
        if (t.cozinha) t,
  };

  /// Os citados num texto já simplificado. "Comida japonesa" fala só da
  /// cozinha: quem a quer não quer qualquer restaurante.
  static Set<Tema> citadosEm(String texto) {
    final todos = {
      for (final t in values)
        if (t.palavras.hasMatch(texto)) t,
    };
    return todos.any((t) => t.cozinha)
        ? todos.difference({restaurante})
        : todos;
  }

  /// Os que costumam agradar às mesmas pessoas.
  Set<Tema> get vizinhos => switch (this) {
    teatro => const {cinema},
    cinema => const {teatro},
    museu => const {arte},
    arte => const {museu},
    mirante => const {atracao},
    atracao => const {mirante},
    _ => const {},
  };
}

/// Um trecho de frase e se ele diz o que a pessoa quer ou o que ela recusa.
typedef Trecho = ({String texto, bool gosta});

/// "Gosto de teatro, mas não de balada" vira dois trechos, simplificados.
List<Trecho> trechosDe(String frase) {
  final trechos = <Trecho>[];
  for (final parte in simplificar(frase).split(_viradas)) {
    var gosta = true;
    for (final texto in parte.split(RegExp('[,;]'))) {
      // Sem verbo, "não gosto de bar, balada" continua o que vinha antes
      if (_recusa.hasMatch(texto)) {
        gosta = false;
      } else if (_quer.hasMatch(texto)) {
        gosta = true;
      }
      if (texto.trim().isNotEmpty) {
        trechos.add((texto: texto.trim(), gosta: gosta));
      }
    }
  }
  return trechos;
}

/// O que a pessoa pede, sem os trechos em que ela recusa algo.
String semRecusas(String frase) => [
  for (final t in trechosDe(frase))
    if (t.gosta) t.texto,
].join(', ');

/// Onde a frase muda de assunto: no ponto, no "mas", no "menos" e no "e" que
/// traz outro verbo.
final _viradas = RegExp(
  r'[.!?\n]|\b(?:mas|porem|but|however)\b|'
  r'(?<!\b(?:ou|pelo|ao) )(?=\b(?:menos|exceto|except)\b)|'
  r'\b(?:e|and)\b(?= (?:(?:eu|i) )?(?:nao|nunca|never|odei|detest|hate|'
  r'dislike|do not|does|don|gost|ador|am[ao]\b|curt|prefir|quer|love|like|'
  r'enjoy|want|prefer))',
);

final _recusa = RegExp(
  r"\b(nao (me )?(gost\w*|curt\w*|amo|ama|ador\w*|quer\w*|suport\w*|de|do|da)|"
  r'odei\w*|detest\w*|evit\w*|menos|exceto|except|'
  r'nunca (vai|vou|gost\w*)|never (go(es)?|likes?)|'
  r"(do|does)(n.?t| not) (really )?(like|love|enjoy|want)|not (into|a fan)|"
  r'hates?|dislikes?|avoids?)\b|'
  // "Balada não" e "but not nightclubs"
  r'\bnao\s*$|^\s*not\b',
);

final _quer = RegExp(
  r'\b(gost\w*|curt[eio]\w*|am[ao]|ador\w*|prefer\w*|quer\w*|tem|onde|'
  r'likes?|loves?|enjoys?|wants?|is there|where)\b',
);

/// Verbos com que a pessoa fala do próprio gosto, e não de um pedido.
final _dizGosto = RegExp(
  r"(?<!\b(?:meu|seu|bom|mau) )\b(gosto|curto|amo|adoro|odeio|detesto)\b|"
  r"\bi (really )?(like|love|enjoy|hate|dislike)\b|"
  r"\bi (do not|don.?t) (really )?(like|love|enjoy)\b",
);

/// A pessoa está contando do que gosta, e não pedindo algo para agora.
bool dizGosto(String mensagem) => _dizGosto.hasMatch(simplificar(mensagem));

/// Gostos ditos numa mensagem, para guardar quando não há inteligência
/// artificial. Só os que o app conhece: nenhum deles é dado sensível.
List<String> gostosDitos(String mensagem) {
  if (!dizGosto(mensagem)) return const [];
  return {
    for (final (:texto, :gosta) in trechosDe(mensagem))
      for (final t in Tema.citadosEm(texto))
        gosta
            ? tr('likes ${t.nome}', 'gosta de ${t.nome}')
            : tr("doesn't like ${t.nome}", 'não gosta de ${t.nome}'),
  }.toList();
}
