import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:kairos/features/roteiros/presentation/textos_roteiro.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);

  group('validarQuando', () {
    Result<DateTime> validar(
      Dia dia, {
      int hora = 19,
      int minuto = 0,
      int? fuso = -180,
      DateTime? agora,
    }) => validarQuando(
      dia: dia,
      hora: hora,
      minuto: minuto,
      fusoMinutos: fuso,
      agora: agora ?? noiteDeDomingo,
    );
    Matcher recusa(String motivo) => isA<Erro<DateTime>>().having(
      (e) => e.falha.mensagem,
      'mensagem',
      contains(motivo),
    );

    test('de hoje até 90 dias à frente', () {
      const hoje = (ano: 2026, mes: 12, dia: 27);
      expect(
        validar(hoje, hora: 21),
        Ok<DateTime>(emSaoPaulo(2026, 12, 27, 21)),
      );
      expect(validar(hoje, hora: 20, minuto: 29), recusa('já passou'));
      expect(
        validar((ano: 2026, mes: 12, dia: 26), hora: 23),
        recusa('já passou'),
      );
      final ultimo = somarDias(hoje, 90);
      expect(ultimo, (ano: 2027, mes: 3, dia: 27));
      expect(validar(ultimo, hora: 23, minuto: 59), isA<Ok<DateTime>>());
      expect(validar(somarDias(hoje, 91), hora: 0), recusa('até 90 dias'));
    });

    test('hoje é o dia do lugar, mesmo que no aparelho já seja amanhã', () {
      // 1h da manhã de segunda em UTC ainda é domingo em São Paulo
      final agora = DateTime.utc(2026, 12, 28, 1);
      expect(
        validar((ano: 2026, mes: 12, dia: 27), hora: 23, agora: agora),
        Ok<DateTime>(emSaoPaulo(2026, 12, 27, 23)),
      );
    });

    test('29 de fevereiro só em ano bissexto', () {
      expect(
        validar((
          ano: 2028,
          mes: 2,
          dia: 29,
        ), agora: emSaoPaulo(2028, 2, 28, 12)),
        Ok<DateTime>(emSaoPaulo(2028, 2, 29, 19)),
      );
      expect(
        validar((
          ano: 2027,
          mes: 2,
          dia: 29,
        ), agora: emSaoPaulo(2027, 2, 28, 12)),
        recusa('não existe'),
      );
    });

    test('horário que não existe é recusado', () {
      const amanha = (ano: 2026, mes: 12, dia: 28);
      for (final (h, m) in const [(24, 0), (-1, 0), (10, 60), (10, -1)]) {
        expect(validar(amanha, hora: h, minuto: m), recusa('não existe'));
      }
    });

    test('sem o fuso do lugar, vale o do aparelho', () {
      expect(
        validar((ano: 2026, mes: 12, dia: 29), fuso: null),
        Ok<DateTime>(DateTime(2026, 12, 29, 19).toUtc()),
      );
    });
  });

  test('choque: conta o que passa da meia-noite, e encostar pode', () {
    final a = marcado('a', emSaoPaulo(2026, 12, 31, 23, 30), [bar, bar]);
    expect(a.fim, emSaoPaulo(2027, 1, 1, 1, 45));
    final dentro = marcado('b', emSaoPaulo(2027, 1, 1, 1), [bar]);
    expect(a.sobrepoe(dentro), isTrue);
    expect(dentro.sobrepoe(a), isTrue);
    final depois = marcado('c', a.fim, [bar]);
    expect(a.sobrepoe(depois), isFalse);
    expect(depois.sobrepoe(a), isFalse);
  });

  test('fica no dia em que começa, na hora do lugar', () {
    final r = marcado('a', emSaoPaulo(2026, 12, 31, 23, 30), [bar]);
    expect(r.dia, (ano: 2026, mes: 12, dia: 31));
    expect(quandoAcontece(r), '31/12/2026, das 23:30 às 0:30');
  });

  test('o título não revela o lugar escondido', () {
    final r = marcado('a', noiteDeDomingo, [
      bar,
      lugarAberto('x', Categoria.balada, adulto: true),
      lugarAberto('y', Categoria.cinema),
    ]);
    expect(r.permitidoPor(const FiltroLugares()), isFalse);
    expect(r.permitidoPor(const FiltroLugares(adultos: true)), isTrue);
    expect(tituloDoRoteiro(r, permitido: true), 'Bar, balada e cinema');
    expect(tituloDoRoteiro(r, permitido: false), 'Roteiro indisponível');
  });

  test('a cópia do lugar não leva programação nem contatos', () {
    final p = ParadaAgendada(
      lugar: PontoInteresse(
        id: 'x',
        nome: 'x',
        categoria: Categoria.bar,
        local: ondeEstou,
        site: Uri.parse('https://exemplo.com'),
        programacao: [
          Programacao(titulo: 't', descricao: '', inicio: noiteDeDomingo),
        ],
        adulto: true,
      ),
      chegada: noiteDeDomingo,
      saida: noiteDeDomingo,
      minutos: 0,
    );
    expect(p.lugar.programacao, isEmpty);
    expect(p.lugar.site, isNull);
    expect(p.lugar.adulto, isTrue);
  });
}
