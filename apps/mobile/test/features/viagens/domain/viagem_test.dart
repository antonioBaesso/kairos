import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';

import '../../../apoio/viagens.dart';

void main() {
  Result<Viagem> criar({
    String nome = 'Férias',
    Cidade? destino = rio,
    Dia? inicio = (ano: 2027, mes: 1, dia: 31),
    Dia? fim = (ano: 2027, mes: 2, dia: 1),
  }) => Viagem.criar(
    id: 'v',
    nome: nome,
    destino: destino,
    inicio: inicio,
    fim: fim,
  );
  String motivo(Result<Viagem> r) => (r as Erro<Viagem>).falha.mensagem;

  test('volta antes da ida é recusada; no mesmo dia, vale', () {
    for (final fim in const [
      (ano: 2027, mes: 1, dia: 30),
      (ano: 2026, mes: 12, dia: 31),
    ]) {
      expect(motivo(criar(fim: fim)), contains('não pode ser antes da ida'));
    }
    expect(criar(fim: (ano: 2027, mes: 1, dia: 31)), isA<Ok<Viagem>>());
    expect(criar(), isA<Ok<Viagem>>());
  });

  test('nome, destino e datas são obrigatórios', () {
    expect(motivo(criar(nome: '  ')), contains('nome'));
    expect(motivo(criar(destino: null)), contains('destino'));
    expect(motivo(criar(inicio: null)), contains('datas'));
    expect(motivo(criar(fim: null)), contains('datas'));
  });

  test('guarda cada lugar uma vez, sem o horário, que envelheceria', () {
    final v = criarViagem('v')
        .comLugar(enseadaGuardada)
        .comLugar(enseadaGuardada);
    expect(v.lugares, hasLength(1));
    expect(v.lugares.single.ponto.endereco, enseada.endereco);
    expect(v.lugares.single.ponto.horario, isNull);
    expect(v.tem(enseada), isTrue);
    expect(v.semLugar(enseada), criarViagem('v'));
  });

  test('o mapa fica em volta do lugar, com o nome do destino se for perto', () {
    final viagem = criarViagem('v');
    expect(
      viagem.centroPara(enseadaGuardada),
      Cidade('Rio de Janeiro', 'RJ', enseada.local),
    );
    const longe = PontoInteresse(
      id: 'longe',
      nome: 'Bar da Serra',
      categoria: Categoria.bar,
      local: Coordenada(-23.5614, -46.6559),
    );
    final centro = viagem.centroPara((ponto: longe, ficticio: false));
    expect(centro.centro, longe.local);
    expect(centro.nome, 'Bar da Serra');
  });
}
