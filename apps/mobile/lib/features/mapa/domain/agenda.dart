import 'package:collection/collection.dart';

import 'ponto_interesse.dart';

/// O que fazer num lugar, só com o que a fonte informou.
sealed class OQueFazer {
  const OQueFazer();

  /// Com o que está acontecendo ou, se não houver, com o que começa nas
  /// próximas 24 horas.
  factory OQueFazer.em(PontoInteresse lugar, DateTime agora) {
    final emOrdem = lugar.programacao.sortedBy((p) => p.inicio);
    final atual = emOrdem.firstWhereOrNull((p) => p.aconteceEm(agora));
    if (atual != null) return Acontecendo(atual);
    final limite = agora.add(const Duration(hours: 24));
    final proxima = emOrdem.firstWhereOrNull(
      (p) => p.inicio.isAfter(agora) && p.inicio.isBefore(limite),
    );
    return proxima == null ? const SemProgramacao() : EmBreve(proxima);
  }
}

final class Acontecendo extends OQueFazer {
  const Acontecendo(this.programacao);

  final Programacao programacao;
}

final class EmBreve extends OQueFazer {
  const EmBreve(this.programacao);

  final Programacao programacao;
}

final class SemProgramacao extends OQueFazer {
  const SemProgramacao();
}
