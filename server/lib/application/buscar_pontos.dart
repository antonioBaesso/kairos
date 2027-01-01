import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

/// Um lugar e a situação dele na hora da consulta.
final class PontoAgora {
  const PontoAgora(this.ponto, {required this.aberto});

  final Ponto ponto;

  /// Nulo quando a fonte não informa o horário.
  final bool? aberto;

  @override
  bool operator ==(Object other) =>
      other is PontoAgora && other.ponto == ponto && other.aberto == aberto;

  @override
  int get hashCode => Object.hash(ponto, aberto);
}

final class PontosEncontrados {
  const PontosEncontrados({
    required this.pontos,
    required this.atualizadoEm,
    required this.atribuicoes,
    required this.demonstracao,
  });

  final List<PontoAgora> pontos;
  final DateTime atualizadoEm;
  final List<String> atribuicoes;
  final bool demonstracao;
}

final class BuscarPontos {
  const BuscarPontos({
    required this.fonte,
    required this.relogio,
    this.maximoPorCategoria = 40,
  });

  final FontePontos fonte;
  final Relogio relogio;

  /// Num centro há mais de mil lugares. O limite é por categoria para que os
  /// restaurantes não escondam o único cinema. Os teatros têm o deles, senão
  /// sumiriam atrás dos pontos turísticos.
  final int maximoPorCategoria;

  /// Os lugares da área mais próximos do centro, do mais perto ao mais longe.
  /// Com [alemDe], em metros, só os que passam dessa distância: num centro
  /// denso, o limite por categoria acaba antes de chegar lá.
  Future<Result<PontosEncontrados>> call(
    Area area,
    Set<Categoria> categorias, {
    int alemDe = 0,
  }) async {
    final List<Ponto> pontos;
    switch (await fonte.buscar(area)) {
      case Ok(:final valor):
        pontos = valor;
      case Erro(:final falha):
        return Erro(falha);
    }
    final proximos =
        [
          for (final p in pontos)
            if (categorias.contains(p.categoria))
              (ponto: p, distancia: area.centro.distanciaAte(p.local)),
        ]..removeWhere(
          (e) =>
              e.distancia > area.raioMetros ||
              alemDe > 0 && e.distancia <= alemDe,
        );
    proximos.sort((a, b) => a.distancia.compareTo(b.distancia));
    final usadas = <(Categoria, bool), int>{};
    proximos.retainWhere((e) {
      final grupo = (e.ponto.categoria, e.ponto.temas.contains('teatro'));
      final vez = usadas[grupo] = (usadas[grupo] ?? 0) + 1;
      return vez <= maximoPorCategoria;
    });
    final agora = relogio.agora().toUtc();
    return Ok(
      PontosEncontrados(
        pontos: [
          for (final (:ponto, distancia: _) in proximos)
            PontoAgora(
              ponto.aPartirDe(agora),
              aberto: ponto.horario?.abertoEm(agora),
            ),
        ],
        atualizadoEm: agora,
        atribuicoes: fonte.atribuicoes,
        demonstracao: fonte.demonstracao,
      ),
    );
  }
}
