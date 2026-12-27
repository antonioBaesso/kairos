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
        atribuicoes: [?fonte.atribuicao],
        demonstracao: fonte.demonstracao,
      ),
    );
  }
}
