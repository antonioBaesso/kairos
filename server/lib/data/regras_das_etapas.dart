import '../core/texto.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';
import 'lugar_adulto.dart';

const voltadoLgbt = 'LGBT';
const aceitaLgbt = 'aceita LGBT';
const lgbtBemVindo = ['welcome', 'yes'];
const lgbtQualquer = [...lgbtVoltado, ...lgbtBemVindo];

/// Em quantas línguas o mapa traz o nome: 22 no Cristo Redentor e nenhuma num
/// prédio comercial. É o único sinal de fama que a fonte dá.
///
/// Sem artigo na Wikipédia não conta: há praças pequenas com nome traduzido.
int fama(Map<String, Object?> marcas) => marcas['wikipedia'] == null
    ? 0
    : marcas.keys.where((c) => c.startsWith('name:')).length;

/// A partir daqui, o lugar é conhecido fora da cidade.
const famoso = 2;

/// Passeios em que a fama vale alguns quilômetros a mais.
const passeios = {
  TipoEtapa.turismo,
  TipoEtapa.museu,
  TipoEtapa.teatro,
  TipoEtapa.parque,
  TipoEtapa.animais,
  TipoEtapa.mercado,
};

/// Salão alugado para festas, que o mapa traz como restaurante ou parque.
final _festaInfantil = RegExp(r'\bbuffet infantil\b');

/// Há supermercados marcados como mercado público.
final _mercadoOuFeira = RegExp(r'\b(mercad(o|ao)|feiras?|market)\b');

bool serveParaEtapa(Map<String, Object?> marcas, TipoEtapa tipo) {
  if (tipo == TipoEtapa.mercado &&
      !_mercadoOuFeira.hasMatch(simplificar('${marcas['name']}'))) {
    return false;
  }
  if (_festaInfantil.hasMatch(simplificar('${marcas['name']}'))) return false;
  final regra = regrasDasEtapas[tipo]!;
  // Museu e obra só são ponto turístico se famosos, como o MASP e a
  // Escadaria Selarón
  if (const ['artwork', 'museum'].contains(marcas['tourism']) &&
      tipo == TipoEtapa.turismo &&
      fama(marcas) < famoso) {
    return false;
  }
  return regra.valores.contains(marcas[regra.chave]) ||
      tipo == TipoEtapa.museu && marcas['amenity'] == 'planetarium' ||
      // Sauna gay que também hospeda aparece no mapa como hotel
      tipo == TipoEtapa.sauna &&
          marcas['sauna'] == 'yes' &&
          lgbtVoltado.contains(marcas['lgbtq']) ||
      // Muitas sorveterias estão no mapa como café
      tipo == TipoEtapa.sorveteria &&
          const ['cafe', 'fast_food'].contains(marcas['amenity']) &&
          '${marcas['cuisine']}'.split(';').contains('ice_cream');
}

typedef RegraDaEtapa = ({
  String chave,
  List<String> valores,
  Categoria categoria,

  /// Até onde procurar qualquer lugar do tipo, mesmo sem as palavras.
  int raio,

  /// Só os conhecidos: há milhares de praças sem nada para fazer.
  bool conhecidos,
});

const raioDaBusca = 8000;

const Map<TipoEtapa, RegraDaEtapa> regrasDasEtapas = {
  TipoEtapa.parque: (
    chave: 'leisure',
    valores: ['park'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: true,
  ),
  TipoEtapa.compras: (
    chave: 'shop',
    valores: ['mall'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.cafe: (
    chave: 'amenity',
    valores: ['cafe'],
    categoria: Categoria.restaurante,
    raio: 1500,
    conhecidos: false,
  ),
  TipoEtapa.restaurante: (
    chave: 'amenity',
    valores: ['restaurant'],
    categoria: Categoria.restaurante,
    raio: 1500,
    conhecidos: false,
  ),
  TipoEtapa.bar: (
    chave: 'amenity',
    valores: ['bar', 'pub', 'biergarten'],
    categoria: Categoria.bar,
    raio: 2000,
    conhecidos: false,
  ),
  TipoEtapa.balada: (
    chave: 'amenity',
    valores: ['nightclub'],
    categoria: Categoria.balada,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.cinema: (
    chave: 'amenity',
    valores: ['cinema'],
    categoria: Categoria.cinema,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.teatro: (
    chave: 'amenity',
    valores: ['theatre', 'arts_centre'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.museu: (
    chave: 'tourism',
    valores: ['museum', 'gallery'],
    categoria: Categoria.turismo,
    raio: 12000,
    conhecidos: false,
  ),
  TipoEtapa.turismo: (
    chave: 'tourism',
    valores: ['attraction', 'viewpoint', 'artwork', 'museum'],
    categoria: Categoria.turismo,
    raio: 12000,
    conhecidos: true,
  ),
  TipoEtapa.sauna: (
    chave: 'leisure',
    valores: ['sauna'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.sorveteria: (
    chave: 'amenity',
    valores: ['ice_cream'],
    categoria: Categoria.restaurante,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.boliche: (
    chave: 'leisure',
    valores: ['bowling_alley'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.praia: (
    chave: 'natural',
    valores: ['beach'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.swing: (
    chave: 'amenity',
    valores: ['swingerclub'],
    categoria: Categoria.balada,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.strip: (
    chave: 'amenity',
    valores: ['stripclub'],
    categoria: Categoria.balada,
    raio: raioDaBusca,
    conhecidos: false,
  ),
  TipoEtapa.animais: (
    chave: 'tourism',
    valores: ['zoo', 'aquarium'],
    categoria: Categoria.turismo,
    raio: 15000,
    conhecidos: false,
  ),
  TipoEtapa.diversoes: (
    chave: 'tourism',
    valores: ['theme_park'],
    categoria: Categoria.turismo,
    raio: 20000,
    conhecidos: false,
  ),
  TipoEtapa.mercado: (
    chave: 'amenity',
    valores: ['marketplace'],
    categoria: Categoria.turismo,
    raio: raioDaBusca,
    conhecidos: false,
  ),
};

/// O tipo do lugar e o público têm marcas próprias no mapa. Como palavras,
/// exigiriam que a boate se chamasse "boate".
final _semValor = RegExp(
  r'\b(gays?|lgbt\w*|queer|lesbicas?|lesbians?|clubs?|clubes?|nightclubs?|'
  r'baladas?|boates?|bar|bars|bares|pubs?|restaurantes?|restaurants?|'
  r'cafes?|cinemas?|saunas?)\b',
);

final _interativo = RegExp(
  r'\b(interativ|interactiv|crianca|child|kid|infant)',
);

/// Qualidades que o mapa não informa e que nenhum lugar traz no nome.
final _vagas = RegExp(
  r'\b(interativ\w*|interactive|criancas?|child|children|famil\w*|indoor|'
  r'cobert\w*|confortave\w*|comfortable|aconchegant\w*|cozy|tranquil\w*|'
  r'quiet|cultura\w*|caminhadas?|brinquedos?|famos\w*|famous|barat\w*|'
  r'cheap|gratis|free|historic\w*|antig\w*|tipic\w*|typical)\b',
);

/// Nestes tipos, o nome do tipo é o próprio pedido.
final _nomeDoTipo = {
  TipoEtapa.sorveteria: RegExp(
    r'\b(sorvetes?|sorveterias?|ice cream|gelat\w*)\b',
  ),
  TipoEtapa.boliche: RegExp(r'\b(boliches?|bowling|alley)\b'),
  TipoEtapa.praia: RegExp(r'\b(praias?|beach|beaches)\b'),
  // "Arte" trazia centros culturais de bairro antes dos pontos famosos
  TipoEtapa.turismo: RegExp(r'\b(artes?|arts?|turis\w*|pontos?|sights?)\b'),
  TipoEtapa.animais: RegExp(r'\b(animais|animals?|zoologicos?|bichos?)\b'),
  TipoEtapa.diversoes: RegExp(
    r'\b(parques?|de|divers\w*|amusement|theme|parks?)\b',
  ),
  TipoEtapa.mercado: RegExp(
    r'\b(mercados?|municipa\w*|feiras?|livres?|de|rua|public|street|'
    r'markets?|marketplaces?)\b',
  ),
  TipoEtapa.swing: RegExp(r'\b(casas?|de|swing\w*)\b'),
  TipoEtapa.strip: RegExp(r'\b(casas?|de|strip\w*)\b'),
};

/// As palavras vêm do modelo: só letras e números entram na consulta.
List<String> palavrasUteis(Etapa etapa) => [
  for (final p in [
    ...etapa.palavras,
    // Nenhum museu se chama "interativo": os que são falam de ciência
    if (etapa.tipo == TipoEtapa.museu &&
        etapa.palavras.any((p) => _interativo.hasMatch(simplificar(p)))) ...[
      'ciencia',
      'planetario',
      'science',
    ],
  ])
    if (simplificar(p)
            .replaceAll(RegExp('[^a-z0-9 ]'), '')
            .replaceAll(_semValor, '')
            .replaceAll(_vagas, '')
            .replaceAll(_nomeDoTipo[etapa.tipo] ?? _semValor, '')
            .replaceAll(RegExp(' +'), ' ')
            .trim()
        case final limpa when limpa.length >= 3 && limpa.length <= 30)
      limpa,
].take(4).toList();

/// O [detalhe] sem as etiquetas de público, a não ser que a pessoa o procure.
String detalheVisivel(String detalhe, {required bool lgbt}) => lgbt
    ? detalhe
    : [
        for (final d in detalhe.split(', '))
          if (d != voltadoLgbt && d != aceitaLgbt) d,
      ].join(', ');
