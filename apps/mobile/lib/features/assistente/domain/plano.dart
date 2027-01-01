import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'assistente.dart';
import 'favoritos_no_roteiro.dart';
import 'tema.dart';

enum Transporte {
  publico('publico', 'Public transport', 'Transporte público'),
  carro('carro', 'Car', 'Carro'),
  aPe('a_pe', 'On foot', 'A pé');

  const Transporte(this.codigo, this._ingles, this._portugues);

  final String codigo;
  final String _ingles;
  final String _portugues;

  String get nome => tr(_ingles, _portugues);

  static Transporte? ler(Object? codigo) =>
      values.where((t) => t.codigo == codigo).firstOrNull;
}

/// O que a pessoa contou de si e o que ela costuma escolher. Fica só no
/// aparelho.
final class Memoria {
  const Memoria({
    this.gostos = const [],
    this.transporte,
    this.transportePorCidade = true,
    this.transportes = const {},
    this.escolhas = const {},
    this.sugeridos = const [],
  });

  static const maximoDeGostos = 30;
  static const _maximoDeSugeridos = 10;

  /// Passando disto, tudo cai à metade: o que ela escolhe hoje vale mais que o
  /// de meses atrás.
  static const _maximoDePontos = 60;

  /// A partir daqui é costume, e não um toque por curiosidade.
  static const _costume = 3;

  /// Frases curtas, como "gosta de sushi", da mais antiga à mais nova.
  final List<String> gostos;

  /// O de onde a pessoa está ou, sem [transportePorCidade], o de toda parte.
  final Transporte? transporte;

  /// Cada cidade escolhida tem o seu, e o app pergunta o que não sabe.
  final bool transportePorCidade;

  /// Pelo nome da cidade.
  final Map<String, Transporte> transportes;

  /// Pontos de cada tema que a pessoa abriu, guardou, pediu ou foi visitar.
  final Map<Tema, int> escolhas;

  /// Os últimos lugares sugeridos no mapa, para não repetir.
  final List<String> sugeridos;

  bool get vazia =>
      gostos.isEmpty &&
      transporte == null &&
      transportes.isEmpty &&
      escolhas.isEmpty;

  /// A memória como vale em [cidade], nula onde a pessoa está.
  Memoria naCidade(String? cidade) => cidade == null || !transportePorCidade
      ? this
      : comTransporte(transportes[cidade]);

  /// Falta perguntar como ela se desloca em [cidade].
  bool faltaTransporteEm(String? cidade) =>
      cidade != null && naCidade(cidade).transporte == null;

  /// Do mais escolhido ao menos.
  List<Tema> get costumes => [
    for (final e in escolhas.entries.sortedBy<num>((e) => -e.value))
      if (e.value >= _costume) e.key,
  ];

  /// Os gostos e, no fim, o que ela costuma escolher, por escrito.
  List<String> get paraOAssistente {
    if (costumes.isEmpty) return gostos;
    final nomes = costumes.take(3).map((t) => t.nome).join(', ');
    return [
      ...gostos.skip(math.max(0, gostos.length - maximoDeGostos + 1)),
      tr('often chooses: $nomes', 'costuma escolher: $nomes'),
    ];
  }

  Memoria comGostos(Iterable<String> novos) {
    // O repetido vai para o fim: vale como dito agora
    final juntos = [
      ...gostos.where((g) => !novos.contains(g)),
      ...novos.toSet(),
    ];
    return _com(
      gostos: juntos.skip(math.max(0, juntos.length - maximoDeGostos)).toList(),
    );
  }

  Memoria semGosto(String gosto) =>
      _com(gostos: [...gostos.where((g) => g != gosto)]);

  Memoria comTransporte(Transporte? transporte, {String? cidade}) =>
      cidade == null || !transportePorCidade
      ? _com(transporte: () => transporte)
      : _com(
          transportes: {
            for (final MapEntry(:key, :value) in transportes.entries)
              if (key != cidade) key: value,
            cidade: ?transporte,
          },
        );

  /// Desligar não apaga os que já foram ditos.
  Memoria comTransportePorCidade({required bool ligado}) =>
      _com(transportePorCidade: ligado);

  /// Tira os [pontos] que uma conversa deu a cada tema.
  Memoria semEscolhas(Map<Tema, int> pontos) => _com(
    escolhas: {
      for (final MapEntry(:key, :value) in escolhas.entries)
        if (value > (pontos[key] ?? 0)) key: value - (pontos[key] ?? 0),
    },
  );

  Memoria comEscolha(Iterable<Tema> temas, int pontos) {
    final novas = {...escolhas};
    for (final t in temas) {
      novas[t] = (novas[t] ?? 0) + pontos;
    }
    return _com(
      escolhas: novas.values.sum <= _maximoDePontos
          ? novas
          : {
              for (final MapEntry(:key, :value) in novas.entries)
                if (value >= 2) key: value ~/ 2,
            },
    );
  }

  Memoria semCostume(Tema tema) => _com(escolhas: {...escolhas}..remove(tema));

  Memoria comSugerido(String id) {
    final novos = [...sugeridos.where((s) => s != id), id];
    return _com(
      sugeridos: novos
          .skip(math.max(0, novos.length - _maximoDeSugeridos))
          .toList(),
    );
  }

  Memoria _com({
    List<String>? gostos,
    Map<Tema, int>? escolhas,
    List<String>? sugeridos,
    Transporte? Function()? transporte,
    bool? transportePorCidade,
    Map<String, Transporte>? transportes,
  }) => Memoria(
    gostos: gostos ?? this.gostos,
    transporte: transporte == null ? this.transporte : transporte(),
    transportePorCidade: transportePorCidade ?? this.transportePorCidade,
    transportes: transportes ?? this.transportes,
    escolhas: escolhas ?? this.escolhas,
    sugeridos: sugeridos ?? this.sugeridos,
  );
}

final class FalhaMemoria extends Falha {
  FalhaMemoria()
    : super(
        tr(
          "Couldn't save on this device. Try again.",
          'Não foi possível guardar no aparelho. Tente de novo.',
        ),
      );
}

abstract interface class RepositorioMemoria {
  /// Vazia quando não há nada guardado ou não dá para ler.
  Future<Memoria> ler();
  Future<Result<void>> gravar(Memoria memoria);
}

/// Quem entra na lista só por ser sensível espera o sim da pessoa.
typedef Aprendido = ({String texto, bool sensivel});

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
  final List<String> linhas;

  /// Pela distância, sem horários nem trânsito.
  final bool estimado;
}

final class ParadaDoPlano {
  const ParadaDoPlano({
    required this.lugar,
    required this.chegada,
    required this.saida,
    required this.motivo,
    required this.trajeto,
  });

  final PontoInteresse lugar;
  final DateTime chegada;
  final DateTime saida;
  final String motivo;
  final Trajeto trajeto;
}

/// O que a inteligência artificial respondeu: um roteiro, uma pergunta com
/// opções ou só um texto.
final class Plano {
  const Plano({
    required this.texto,
    this.opcoes = const [],
    this.paradas = const [],
    this.volta,
    this.aprendidos = const [],
    this.transporte,
    this.favoritos,
  });

  final String texto;

  /// Nulo quando não fizeram diferença.
  final SobreFavoritos? favoritos;
  final List<String> opcoes;
  final List<ParadaDoPlano> paradas;

  /// Até o ponto de partida. Nulo quando não há como voltar.
  final Trajeto? volta;
  final List<Aprendido> aprendidos;

  /// O que a pessoa acabou de dizer que prefere.
  final Transporte? transporte;

  /// Troca cada lugar pelo mesmo que está no mapa, que pode ter foto.
  Plano comLugaresDe(List<PontoInteresse> noMapa) {
    final porId = {for (final l in noMapa) l.id: l};
    return Plano(
      texto: texto,
      opcoes: opcoes,
      paradas: [
        for (final p in paradas)
          ParadaDoPlano(
            lugar: porId[p.lugar.id] ?? p.lugar,
            chegada: p.chegada,
            saida: p.saida,
            motivo: p.motivo,
            trajeto: p.trajeto,
          ),
      ],
      volta: volta,
      aprendidos: aprendidos,
      transporte: transporte,
      favoritos: favoritos,
    );
  }
}

typedef FalaAnterior = ({bool daPessoa, String texto});

final class PedidoDePlano {
  const PedidoDePlano({
    required this.mensagem,
    required this.contexto,
    required this.memoria,
    this.conversa = const [],
    this.temRoteiro = false,
    this.adultos = false,
    this.favoritos = const [],
    this.usarFavoritos,
    this.favoritosAntes,
  });

  final String mensagem;
  final Contexto contexto;
  final Memoria memoria;
  final List<FalaAnterior> conversa;

  /// Há um roteiro em [conversa] que pode ser ajustado.
  final bool temRoteiro;
  final bool adultos;

  /// Os ids dos que a pessoa pode ver agora.
  final List<String> favoritos;

  /// Nulo quando ela ainda não disse.
  final bool? usarFavoritos;

  /// O que valeu para o roteiro que este pedido pode ajustar.
  final bool? favoritosAntes;
}

abstract interface class Planejador {
  /// Nulo quando a inteligência artificial está desligada ou sem cota.
  Future<Result<Plano?>> planejar(PedidoDePlano pedido);
}

/// Na demonstração, tudo sai das regras do app.
final class SemPlanejador implements Planejador {
  const SemPlanejador();

  @override
  Future<Result<Plano?>> planejar(PedidoDePlano pedido) async => const Ok(null);
}
