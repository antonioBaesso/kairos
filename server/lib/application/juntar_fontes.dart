import 'package:collection/collection.dart';

import '../core/result.dart';
import '../core/texto.dart';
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
    if (juntos.isEmpty) return juntos.addAll(novos);
    // Só entre fontes diferentes, e só com quem tem o mesmo nome: uma cidade
    // tem milhares de lugares, e isto roda a cada consulta
    final porNome = <String, List<int>>{};
    for (final (i, p) in juntos.indexed) {
      (porNome[simplificar(p.nome)] ??= []).add(i);
    }
    for (final novo in novos) {
      final i = porNome[simplificar(novo.nome)]?.firstWhereOrNull(
        (i) => novo.mesmoLugarQue(juntos[i]),
      );
      if (i == null) {
        juntos.add(novo);
      } else {
        juntos[i] = juntos[i].comProgramacao([
          ...juntos[i].programacao,
          ...novo.programacao,
        ]);
      }
    }
  }
}
