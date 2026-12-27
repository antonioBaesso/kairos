import 'dart:async';
import 'dart:math';

import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

/// Guarda em memória as respostas de uma fonte lenta ou com limite de uso.
///
/// Pede por quadrados de cerca de 1 km, e não pela posição da pessoa. Assim
/// quem está perto aproveita a mesma resposta, e a posição exata não sai do
/// servidor nem fica guardada nele.
final class FonteComCache implements FontePontos {
  FonteComCache(
    this._fonte,
    this._relogio, {
    this.validade = const Duration(hours: 1),
    this.maximo = 200,
  });

  final FontePontos _fonte;
  final Relogio _relogio;
  final Duration validade;

  /// Quantas regiões ficam guardadas.
  final int maximo;

  /// Com a fonte fora do ar, melhor uma lista de ontem do que nenhuma.
  static const _reserva = Duration(hours: 24);

  /// Sem isso, cada app aberto insistiria numa fonte que já não responde.
  static const _descanso = Duration(seconds: 30);

  /// Menos do que o app espera. A busca continua, e a próxima a aproveita.
  static const _espera = Duration(seconds: 8);

  static const _grausPorLado = 0.01;

  /// Do centro do quadrado até o canto, no equador, onde ele é maior.
  static const _metrosDeFolga = 800;

  static const _passoDoRaio = 1000;

  final _guardados = <(int, int, int), _Guardado>{};

  @override
  bool get demonstracao => _fonte.demonstracao;

  @override
  List<String> get atribuicoes => _fonte.atribuicoes;

  @override
  Future<Result<List<Ponto>>> buscar(Area area) {
    final linha = (area.centro.lat / _grausPorLado).round();
    final coluna = (area.centro.lng / _grausPorLado).round();
    // Sem isso, cada metro a mais no raio seria um pedido novo
    final raio = (area.raioMetros / _passoDoRaio).ceil() * _passoDoRaio;
    final chave = (linha, coluna, raio);
    // Volta para o fim da fila: sai primeiro quem está há mais tempo sem uso
    final g = _guardados.remove(chave) ?? _Guardado();
    _guardados[chave] = g;
    while (_guardados.length > maximo) {
      _guardados.remove(_guardados.keys.first);
    }

    final agora = _relogio.agora();
    if (g.lista case final lista? when _recente(g.em, validade, agora)) {
      return Future.value(Ok(lista));
    }
    if (g.falha case final falha?
        when g.busca == null && _recente(g.falhouEm, _descanso, agora)) {
      return Future.value(_reservaOu(g, falha, agora));
    }
    final busca = g.busca ??= _atualizar(
      g,
      Area(
        centro: Coordenada(
          _arredondar(linha * _grausPorLado, 90),
          _arredondar(coluna * _grausPorLado, 180),
        ),
        raioMetros: raio + _metrosDeFolga,
      ),
    );
    return busca
        .then((_) => g.falha)
        .timeout(
          _espera,
          onTimeout: () =>
              const FonteIndisponivel('a fonte de lugares está demorando'),
        )
        .then(
          (falha) => falha == null
              ? Ok(g.lista!)
              : _reservaOu(g, falha, _relogio.agora()),
        );
  }

  Future<void> _atualizar(_Guardado g, Area area) async {
    try {
      switch (await _fonte.buscar(area)) {
        case Ok(:final valor):
          g
            ..lista = valor
            ..em = _relogio.agora()
            ..falha = null;
        case Erro(:final falha):
          g
            ..falha = falha
            ..falhouEm = _relogio.agora();
      }
    } finally {
      g.busca = null;
    }
  }

  static Result<List<Ponto>> _reservaOu(
    _Guardado g,
    Falha falha,
    DateTime agora,
  ) => switch (g.lista) {
    final lista? when _recente(g.em, _reserva, agora) => Ok(lista),
    _ => Erro(falha),
  };

  static bool _recente(DateTime? em, Duration limite, DateTime agora) =>
      em != null && agora.difference(em) < limite;

  /// Tira as sobras da conta em ponto flutuante, como em -23.560000000000002.
  static double _arredondar(double graus, double limite) =>
      min(limite, max(-limite, double.parse(graus.toStringAsFixed(2))));
}

final class _Guardado {
  List<Ponto>? lista;
  DateTime? em;
  Falha? falha;
  DateTime? falhouEm;
  Future<void>? busca;
}
