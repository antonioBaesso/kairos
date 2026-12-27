import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/agenda.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

final _agora = DateTime.utc(2026, 12, 27, 20);

Programacao _evento(String titulo, double inicio, double fim) => Programacao(
  titulo: titulo,
  descricao: '',
  inicio: _agora.add(Duration(minutes: (inicio * 60).round())),
  fim: _agora.add(Duration(minutes: (fim * 60).round())),
);

String _oQueFazer(List<Programacao> programacao) => switch (OQueFazer.em(
  PontoInteresse(
    id: 'a',
    nome: 'A',
    categoria: Categoria.bar,
    local: const Coordenada(0, 0),
    programacao: programacao,
  ),
  _agora,
)) {
  Acontecendo(:final programacao) => 'agora: ${programacao.titulo}',
  EmBreve(:final programacao) => 'em breve: ${programacao.titulo}',
  SemProgramacao() => 'nada',
};

void main() {
  test('o que acontece agora vem antes do que vai começar', () {
    expect(
      _oQueFazer([_evento('depois', 1, 2), _evento('já', -1, 1)]),
      'agora: já',
    );
  });

  test('sem hora de término, só vale até começar', () {
    Programacao semFim(int horas) => Programacao(
      titulo: 'show',
      descricao: '',
      inicio: _agora.add(Duration(hours: horas)),
    );
    expect(_oQueFazer([semFim(1)]), 'em breve: show');
    expect(_oQueFazer([semFim(0)]), 'nada');
    expect(_oQueFazer([semFim(-1), _evento('filme', 2, 3)]), 'em breve: filme');
  });

  test('sem nada agora, vale o próximo a começar', () {
    expect(
      _oQueFazer([_evento('b', 5, 6), _evento('a', 2, 3), _evento('c', -3, 0)]),
      'em breve: a',
    );
  });

  test('começa na hora exata e termina na hora exata', () {
    expect(_oQueFazer([_evento('x', 0, 1)]), 'agora: x');
    expect(_oQueFazer([_evento('x', -1, 0)]), 'nada');
  });

  test('passado, distante ou não informado não viram sugestão', () {
    expect(_oQueFazer([]), 'nada');
    expect(_oQueFazer([_evento('ontem', -9, -8)]), 'nada');
    expect(_oQueFazer([_evento('depois de amanhã', 40, 42)]), 'nada');
  });
}
