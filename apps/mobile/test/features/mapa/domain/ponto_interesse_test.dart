import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

void main() {
  final inicio = DateTime.utc(2026, 12, 27, 23);
  final fim = DateTime.utc(2026, 12, 28, 1);
  Programacao jazz({String titulo = 'Jazz'}) => Programacao(
    titulo: titulo,
    descricao: 'Trio ao vivo',
    inicio: inicio,
    fim: fim,
  );

  test('a programação vale do início, inclusive, até o fim, exclusive', () {
    const instante = Duration(milliseconds: 1);
    expect(jazz().aconteceEm(inicio.subtract(instante)), isFalse);
    expect(jazz().aconteceEm(inicio), isTrue);
    expect(jazz().aconteceEm(fim.subtract(instante)), isTrue);
    expect(jazz().aconteceEm(fim), isFalse);
  });

  test('lugares com o mesmo conteúdo são iguais; qualquer mudança conta', () {
    PontoInteresse bar({int fecha = 60, String titulo = 'Jazz'}) =>
        PontoInteresse(
          id: 'b',
          nome: 'Bar',
          categoria: Categoria.bar,
          local: const Coordenada(1, 2),
          horario: Horario(
            fusoMinutos: -180,
            periodos: [Periodo(dia: 1, abre: 600, fecha: fecha)],
          ),
          programacao: [jazz(titulo: titulo)],
        );

    expect(bar(), bar());
    expect(bar().hashCode, bar().hashCode);
    expect(bar(fecha: 120), isNot(bar()));
    expect(bar(titulo: 'Samba'), isNot(bar()));
  });
}
