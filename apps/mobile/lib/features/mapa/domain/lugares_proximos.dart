import 'package:collection/collection.dart';
import 'package:kairos/core/result.dart';

import 'coordenada.dart';
import 'ponto_interesse.dart';

/// O que a fonte informou sobre os arredores, e quando.
final class LugaresProximos {
  const LugaresProximos({
    required this.lugares,
    required this.atualizadoEm,
    this.demonstracao = false,
    this.atribuicoes = const [],
  });

  final List<PontoInteresse> lugares;
  final DateTime atualizadoEm;

  /// Lugares fictícios: a tela mostra o selo "Demonstração".
  final bool demonstracao;

  /// Créditos das fontes, que a tela precisa mostrar.
  final List<String> atribuicoes;

  @override
  bool operator ==(Object other) =>
      other is LugaresProximos &&
      other.atualizadoEm == atualizadoEm &&
      other.demonstracao == demonstracao &&
      const ListEquality<PontoInteresse>().equals(other.lugares, lugares) &&
      const ListEquality<String>().equals(other.atribuicoes, atribuicoes);

  @override
  int get hashCode => Object.hash(
    atualizadoEm,
    demonstracao,
    Object.hashAll(lugares),
    Object.hashAll(atribuicoes),
  );
}

final class FalhaLugares extends Falha {
  const FalhaLugares(super.mensagem);
}

abstract interface class RepositorioLugares {
  Future<Result<LugaresProximos>> buscar(Coordenada centro);
}
