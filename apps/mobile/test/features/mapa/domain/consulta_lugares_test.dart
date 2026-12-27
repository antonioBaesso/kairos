import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

void main() {
  final sempreAberto = Horario(
    fusoMinutos: -180,
    periodos: [
      for (var dia = 1; dia <= 7; dia++)
        Periodo(dia: dia, abre: 0, fecha: 24 * 60),
    ],
  );
  const fechado = Horario(fusoMinutos: -180, periodos: []);
  PontoInteresse lugar(String nome, Categoria c, [Horario? horario]) =>
      PontoInteresse(
        id: nome,
        nome: nome,
        categoria: c,
        local: ondeEstou,
        horario: horario,
      );
  final lugares = [
    lugar('Bar do Pátio', Categoria.bar, sempreAberto),
    lugar('Bar Fechado', Categoria.bar, fechado),
    lugar('Boteco Sem Horário', Categoria.bar),
    lugar('Cine Aurora', Categoria.cinema, sempreAberto),
    lugar('Casa Manjericão', Categoria.restaurante, fechado),
    lugar('Subsolo', Categoria.balada, fechado),
    lugar('Mirante da Vila', Categoria.turismo),
  ];

  for (final (texto, esperados) in [
    ('patio', ['Bar do Pátio']),
    ('PÁTIO', ['Bar do Pátio']),
    ('manjericao', ['Casa Manjericão']),
    ('bares', ['Bar do Pátio', 'Bar Fechado', 'Boteco Sem Horário']),
    ('bar aberto agora', ['Bar do Pátio']),
    ('  Aberto,  agora ', ['Bar do Pátio', 'Cine Aurora']),
    ('abertos', ['Bar do Pátio', 'Cine Aurora']),
    ('cine', ['Cine Aurora']),
    ('restaurantes', ['Casa Manjericão']),
    ('festa', ['Subsolo']),
    ('ponto turístico', ['Mirante da Vila']),
    ('turismo', ['Mirante da Vila']),
    ('bar do patio', ['Bar do Pátio']),
    ('bar aurora', <String>[]),
    ('padaria', <String>[]),
  ]) {
    test('"$texto"', () {
      final consulta = ConsultaLugares.ler(texto)!;
      expect([
        for (final l in lugares)
          if (consulta.aceita(l, noiteDeDomingo)) l.nome,
      ], esperados);
    });
  }

  test('texto que não pede nada não é busca', () {
    for (final t in ['', '   ', '...', ' de ']) {
      expect(ConsultaLugares.ler(t), isNull, reason: '"$t"');
    }
  });
}
