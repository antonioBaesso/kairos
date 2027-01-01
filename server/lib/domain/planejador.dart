import '../core/result.dart';
import '../core/texto.dart';
import 'assistente.dart';
import 'coordenada.dart';
import 'ponto.dart';

enum TipoEtapa {
  parque,
  compras,
  cafe,
  restaurante,
  bar,
  balada,
  cinema,
  teatro,
  museu,
  turismo,
  sauna,
  sorveteria,
  boliche,
  praia,
  animais,
  diversoes,
  mercado,
  swing,
  strip,

  /// O que o app não sabe procurar, como farmácia. Nunca vira busca.
  outro,
}

enum Transporte {
  publico('publico'),
  carro('carro'),
  aPe('a_pe');

  const Transporte(this.codigo);

  final String codigo;

  static Transporte? ler(Object? codigo) =>
      values.where((t) => t.codigo == codigo).firstOrNull;
}

typedef FalaAnterior = ({bool daPessoa, String texto});

/// O que a pessoa contou de si. Os sensíveis só são guardados com o sim dela.
typedef Aprendido = ({String texto, bool sensivel});

/// Os lugares de que a pessoa gosta e o que ela disse sobre usá-los agora. O
/// servidor não os guarda, e o modelo não fica sabendo que são favoritos.
final class Favoritos {
  const Favoritos({this.ids = const {}, this.usar, this.antes});

  final Set<String> ids;

  /// Nulo quando ela ainda não disse.
  final bool? usar;

  /// O que valeu para o roteiro que este pedido pode ajustar.
  final bool? antes;
}

final class PedidoDePlano {
  const PedidoDePlano({
    required this.mensagem,
    required this.centro,
    required this.momento,
    this.conversa = const [],
    this.gostos = const [],
    this.transporte,
    this.temRoteiro = false,
    this.adultos = false,
    this.favoritos = const Favoritos(),
  });

  final String mensagem;

  /// De onde a pessoa sai. Não vai para o modelo.
  final Coordenada centro;
  final Momento momento;
  final List<FalaAnterior> conversa;
  final List<String> gostos;
  final Transporte? transporte;

  /// Há um roteiro em [conversa] que este pedido pode ajustar.
  final bool temRoteiro;
  final bool adultos;
  final Favoritos favoritos;

  /// A pessoa pediu lugares LGBT nesta conversa. Se só os gostos dizem isso,
  /// eles vêm antes, mas os comuns também servem.
  bool get pediuLgbt => [
    mensagem,
    for (final f in conversa)
      if (f.daPessoa) f.texto,
  ].any(_falaDeLgbt);

  /// Ela tocou no assunto, agora ou nos gostos. Sem isso, o modelo nem sabe que
  /// um lugar recebe esse público: ele supunha algo sobre a pessoa.
  bool get falouDeLgbt => pediuLgbt || gostos.any(_falaDeLgbt);
}

bool _falaDeLgbt(String texto) => _lgbt.hasMatch(simplificar(texto));

final _lgbt = RegExp(
  r'\b(gays?|gls|lgbt\w*|queer|lesbic\w*|lesbian\w*|homosse\w*|homosex\w*)\b',
);

final class Etapa {
  const Etapa({
    required this.tipo,
    required this.chegada,
    required this.minutos,
    this.palavras = const [],
    this.lgbt = false,
    this.manter,
  });

  final TipoEtapa tipo;
  final DateTime chegada;
  final int minutos;
  final List<String> palavras;
  final bool lgbt;

  /// Nome do lugar do roteiro anterior que continua nesta etapa.
  final String? manter;
}

enum Acao { roteiro, pergunta, conversa }

/// O pedido, depois de lido pelo modelo.
final class Entendido {
  const Entendido({
    required this.acao,
    this.texto = '',
    this.opcoes = const [],
    this.etapas = const [],
    this.aprendidos = const [],
    this.transporte,
  });

  final Acao acao;
  final String texto;
  final List<String> opcoes;
  final List<Etapa> etapas;
  final List<Aprendido> aprendidos;
  final Transporte? transporte;
}

final class Candidato {
  const Candidato({
    required this.ponto,
    required this.metros,
    required this.combina,
    this.lgbt = false,
    this.detalhe = '',
  });

  final Ponto ponto;
  final int metros;

  /// Tem o que a etapa pede, e não só o tipo certo.
  final bool combina;

  /// Voltado ao público LGBT ou que diz recebê-lo bem.
  final bool lgbt;
  final String detalhe;
}

typedef Escolha = ({int etapa, String id, String motivo});
typedef Montagem = ({String texto, List<Escolha> escolhas});

/// O modelo de linguagem. Nulo quando a cota gratuita acabou.
abstract interface class Planejador {
  Future<Result<Entendido?>> entender(PedidoDePlano pedido);
  Future<Result<Montagem?>> montar(
    PedidoDePlano pedido,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
  );
}

abstract interface class BuscaDeEtapas {
  /// Uma lista por etapa, dos que mais combinam aos que menos combinam.
  Future<Result<List<List<Candidato>>>> buscar(
    Coordenada centro,
    List<Etapa> etapas,
  );
}

final class Trajeto {
  const Trajeto({
    required this.modo,
    required this.saida,
    required this.chegada,
    this.linhas = const [],
    this.estimado = false,
  });

  final Transporte modo;
  final DateTime saida;
  final DateTime chegada;

  /// Ônibus, metrô e trem, na ordem em que a pessoa os pega.
  final List<String> linhas;

  /// Calculado pela distância, sem horários nem trânsito.
  final bool estimado;
}

abstract interface class Trajetos {
  /// Para chegar até [hora] ou, com [saindo], para sair a partir dela. Nulo
  /// quando não há como ir ou a fonte não respondeu.
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  });
}

final class ParadaPlanejada {
  const ParadaPlanejada({
    required this.ponto,
    required this.chegada,
    required this.saida,
    required this.motivo,
    required this.trajeto,
  });

  final Ponto ponto;
  final DateTime chegada;
  final DateTime saida;
  final String motivo;
  final Trajeto trajeto;
}

enum SobreFavoritos {
  /// Há um que cabe: o app pergunta antes de montar.
  perguntar,

  /// A pessoa quer usá-los, e nenhum cabe.
  nenhum,

  /// O roteiro tem pelo menos um.
  usados,

  /// Ficaram de fora porque a pessoa pediu.
  fora,
}

/// O que o app mostra.
final class Plano {
  const Plano({
    required this.acao,
    required this.texto,
    this.opcoes = const [],
    this.paradas = const [],
    this.volta,
    this.aprendidos = const [],
    this.transporte,
    this.favoritos,
  });

  final Acao acao;
  final String texto;
  final List<String> opcoes;
  final List<ParadaPlanejada> paradas;

  /// Até o ponto de partida. Nulo sem roteiro ou sem como voltar.
  final Trajeto? volta;
  final List<Aprendido> aprendidos;

  /// O que a pessoa disse agora, para o app guardar.
  final Transporte? transporte;

  /// Nulo quando não fizeram diferença.
  final SobreFavoritos? favoritos;
}
