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

  /// A mesma lista com as mudanças de [m].
  LugaresProximos com(LugaresMudaram m) {
    final novos = {for (final l in m.alterados) l.id: l};
    return _com(m.atualizadoEm, [
      for (final l in lugares)
        if (!m.removidos.contains(l.id)) novos.remove(l.id) ?? l,
      ...novos.values,
    ]);
  }

  /// A mesma lista, conferida em [hora].
  LugaresProximos conferidos(DateTime hora) => _com(hora, lugares);

  /// A mesma lista, sem os lugares que [aceita] recusa.
  LugaresProximos somente(bool Function(PontoInteresse) aceita) =>
      _com(atualizadoEm, lugares.where(aceita).toList());

  LugaresProximos _com(DateTime hora, List<PontoInteresse> lista) =>
      LugaresProximos(
        lugares: lista,
        atualizadoEm: hora,
        demonstracao: demonstracao,
        atribuicoes: atribuicoes,
      );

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

/// O que chega enquanto se acompanha um lugar do mapa.
sealed class NovidadeLugares {
  const NovidadeLugares();
}

final class ListaCompleta extends NovidadeLugares {
  const ListaCompleta(this.dados);

  final LugaresProximos dados;
}

final class LugaresMudaram extends NovidadeLugares {
  const LugaresMudaram({
    required this.alterados,
    required this.removidos,
    required this.atualizadoEm,
  });

  /// Lugares novos ou com algum campo diferente.
  final List<PontoInteresse> alterados;
  final Set<String> removidos;
  final DateTime atualizadoEm;
}

/// A fonte conferiu, e tudo continua igual.
final class NadaMudou extends NovidadeLugares {
  const NadaMudou();
}

abstract interface class RepositorioLugares {
  /// [metros] é o raio; sem ele, vale o padrão da fonte. Com [alemDe], a
  /// fonte pode trazer só os lugares mais longe que isso.
  Future<Result<LugaresProximos>> buscar(
    Coordenada centro, {
    int? metros,
    int? alemDe,
  });

  /// Manda a lista completa e depois as novidades. Termina quando a conexão
  /// cai; se foi por uma falha, ela vem antes do fim.
  Stream<Result<NovidadeLugares>> acompanhar(Coordenada centro);
}
