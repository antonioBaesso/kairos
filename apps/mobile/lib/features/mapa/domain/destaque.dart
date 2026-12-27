import 'agenda.dart';
import 'coordenada.dart';
import 'ponto_interesse.dart';

typedef Destaque = ({PontoInteresse lugar, OQueFazer oQueFazer});

/// O que vale mostrar primeiro: o mais perto com algo acontecendo ou, se não
/// houver, o que começa antes. Nulo sem programação informada.
Destaque? destaqueEm(
  List<PontoInteresse> lugares,
  Coordenada centro,
  DateTime agora,
) {
  Destaque? melhor;
  num? menor;
  for (final lugar in lugares) {
    final oQueFazer = OQueFazer.em(lugar, agora);
    // O que já acontece vem antes de tudo o que ainda vai começar
    final num ordem = switch (oQueFazer) {
      Acontecendo() => centro.distanciaAte(lugar.local) - 1e9,
      EmBreve(:final programacao) =>
        programacao.inicio.difference(agora).inSeconds,
      SemProgramacao() => double.infinity,
    };
    if (ordem < (menor ?? double.infinity)) {
      menor = ordem;
      melhor = (lugar: lugar, oQueFazer: oQueFazer);
    }
  }
  return melhor;
}
