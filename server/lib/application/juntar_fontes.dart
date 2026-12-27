import '../core/result.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';

/// Várias fontes como se fossem uma. A falha de uma não derruba as outras.
final class JuntarFontes implements FontePontos {
  const JuntarFontes(this.fontes);

  /// Da principal para as que só completam.
  final List<FontePontos> fontes;

  @override
  bool get demonstracao => fontes.any((f) => f.demonstracao);

  @override
  List<String> get atribuicoes => [for (final f in fontes) ...f.atribuicoes];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    final resultados = await Future.wait([
      for (final f in fontes) f.buscar(area),
    ]);
    final juntos = <Ponto>[];
    Falha? falha;
    for (final r in resultados) {
      switch (r) {
        case Ok(:final valor):
          _somar(juntos, valor);
        case Erro(falha: final f):
          falha ??= f;
      }
    }
    // Lista vazia diria "não há nada por aqui", o que não se sabe
    return juntos.isEmpty && falha != null ? Erro(falha) : Ok(juntos);
  }

  /// O mesmo lugar em duas fontes vira um só, com a programação das duas.
  static void _somar(List<Ponto> juntos, List<Ponto> novos) {
    final anteriores = juntos.length;
    for (final novo in novos) {
      final i = juntos.indexWhere(novo.mesmoLugarQue);
      if (i >= 0 && i < anteriores) {
        juntos[i] = juntos[i].comProgramacao([
          ...juntos[i].programacao,
          ...novo.programacao,
        ]);
      } else {
        juntos.add(novo);
      }
    }
  }
}
