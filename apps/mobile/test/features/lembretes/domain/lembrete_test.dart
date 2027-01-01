import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/lembretes/domain/lembrete.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';

import '../../../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('a', Categoria.bar);
  final inicio = emSaoPaulo(2026, 12, 29, 19);
  final roteiro = marcado('1', inicio, [bar], ficticio: false);
  List<Lembrete> de(
    List<RoteiroAgendado> roteiros,
    DateTime agora, {
    FiltroLugares filtro = const FiltroLugares(),
  }) => lembretesDe(roteiros, filtro: filtro, agora: agora);

  test('avisa um dia e duas horas antes, com a hora do lugar', () {
    final [dia, hora] = de([roteiro], emSaoPaulo(2026, 12, 27, 20));
    expect(dia.quando, emSaoPaulo(2026, 12, 28, 19));
    expect(dia.titulo, 'Amanhã às 19:00: Bar');
    expect(dia.texto, 'Começa em Lugar a.');
    expect(dia.caminho, '/roteiros/1');
    expect(hora.quando, emSaoPaulo(2026, 12, 29, 17));
    expect(hora.titulo, 'Hoje às 19:00: Bar');
    expect(hora.id, isNot(dia.id));
  });

  test('o aviso vencido só fica enquanto o aparelho pode atrasá-lo', () {
    expect(de([roteiro], emSaoPaulo(2026, 12, 28, 19, 30)), hasLength(2));
    expect(de([roteiro], emSaoPaulo(2026, 12, 29, 10)), hasLength(1));
    expect(de([roteiro], emSaoPaulo(2026, 12, 29, 17, 10)), hasLength(1));
    expect(de([roteiro], emSaoPaulo(2026, 12, 29, 18)), isEmpty);
    expect(de([roteiro], emSaoPaulo(2026, 12, 30)), isEmpty);
  });

  test('perto da meia-noite, diz o dia da semana: o aviso pode atrasar', () {
    final tarde = marcado('3', emSaoPaulo(2026, 12, 29, 23, 30), [bar]);
    final [dia, hora] = de([tarde], emSaoPaulo(2026, 12, 27));
    expect(dia.titulo, 'Terça às 23:30: Bar');
    expect(hora.titulo, 'Hoje às 23:30: Bar');
    // Avisa às 23:00 do dia anterior
    final madrugada = marcado('4', emSaoPaulo(2026, 12, 29, 1), [bar]);
    expect(
      de([madrugada], emSaoPaulo(2026, 12, 27)).last.titulo,
      'Terça às 1:00: Bar',
    );
  });

  test('em inglês', () {
    idiomaAtual = Idioma.ingles;
    addTearDown(() => idiomaAtual = Idioma.portugues);
    final [dia, hora] = de([roteiro], emSaoPaulo(2026, 12, 27));
    expect(dia.titulo, 'Tomorrow at 19:00: Bar');
    expect(hora.titulo, 'Today at 19:00: Bar');
    expect(hora.texto, 'Starts at Lugar a.');
  });

  test('roteiro com lugar escondido não avisa; o de exemplo diz que é', () {
    final adulto = lugarAberto('segredo', Categoria.balada, adulto: true);
    final secreto = marcado('2', inicio, [bar, adulto]);
    final antes = emSaoPaulo(2026, 12, 27);
    expect(de([secreto], antes), isEmpty);
    final [dia, _] = de(
      [secreto],
      antes,
      filtro: const FiltroLugares(adultos: true),
    );
    expect(dia.texto, startsWith('Demonstração.'));
  });

  test('com muitos, ficam os mais próximos, cada um com o seu número', () {
    final muitos = [
      for (var i = 80; i > 0; i--)
        marcado('${1798000000000000 + i}', inicio.add(Duration(days: i)), [
          bar,
        ]),
    ];
    final lembretes = de(muitos, emSaoPaulo(2026, 12, 27));
    expect(lembretes, hasLength(maximoDeLembretes));
    expect(lembretes.first.quando, inicio);
    expect({for (final l in lembretes) l.id}, hasLength(maximoDeLembretes));
    for (final l in lembretes) {
      expect(l.id, inInclusiveRange(0, 0x7fffffff));
    }
  });
}
