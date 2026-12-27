import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

final class PontosEncontrados {
  const PontosEncontrados({
    required this.pontos,
    required this.atualizadoEm,
    required this.atribuicoes,
    required this.demonstracao,
  });

  final List<Ponto> pontos;
  final DateTime atualizadoEm;
  final List<String> atribuicoes;
  final bool demonstracao;
}

final class BuscarPontos {
  const BuscarPontos({required this.fonte, required this.relogio});

  final FontePontos fonte;
  final Relogio relogio;

  /// Lugares dentro da área, do mais perto ao mais longe.
  Future<Result<PontosEncontrados>> call(
    Area area,
    Set<Categoria> categorias,
  ) async {
    final List<Ponto> pontos;
    switch (await fonte.buscar(area)) {
      case Ok(:final valor):
        pontos = valor;
      case Erro(:final falha):
        return Erro(falha);
    }
    final proximos = [
      for (final p in pontos)
        if (categorias.contains(p.categoria))
          (ponto: p, distancia: area.centro.distanciaAte(p.local)),
    ]..removeWhere((e) => e.distancia > area.raioMetros);
    proximos.sort((a, b) => a.distancia.compareTo(b.distancia));
    return Ok(
      PontosEncontrados(
        pontos: [for (final e in proximos) e.ponto],
        atualizadoEm: relogio.agora().toUtc(),
        atribuicoes: [?fonte.atribuicao],
        demonstracao: fonte.demonstracao,
      ),
    );
  }
}
