import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/recusas.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/assistente/domain/surpresa.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  final tarde = emSaoPaulo(2026, 12, 27, 18);

  List<Parada> sortear(
    List<PontoInteresse> lugares, {
    int semente = 1,
    int quantas = 2,
    int km = 3,
    DateTime? inicio,
  }) => sortearParadas(
    lugares,
    centro: ondeEstou,
    inicio: inicio ?? tarde,
    km: km,
    transporte: Transporte.publico,
    sorte: Random(semente),
    quantas: quantas,
  );
  List<String> ids(List<Parada> p) => [for (final x in p) x.lugar.id];

  final lugares = [
    lugarAberto('bar', Categoria.bar),
    lugarAberto('comida', Categoria.restaurante, passo: 4),
    lugarAberto('vista', Categoria.turismo, passo: 8),
    lugarAberto('bar2', Categoria.bar, passo: 12),
  ];

  test('a mesma semente dá a mesma surpresa; outras variam', () {
    expect(ids(sortear(lugares)), ids(sortear(lugares)));
    expect({
      for (var s = 0; s < 20; s++) ids(sortear(lugares, semente: s)).join(),
    }, hasLength(greaterThan(1)));
  });

  test('são duas paradas em até 3 horas, abertas durante a visita', () {
    for (var s = 0; s < 30; s++) {
      final p = sortear(lugares, semente: s);
      expect(p, hasLength(2));
      expect(p[0].lugar.id, isNot(p[1].lugar.id));
      expect(p[1].chegada.isBefore(p[0].saida), isFalse);
      expect(p[1].saida.difference(tarde), lessThanOrEqualTo(_tresHoras));
    }
  });

  test('fechado, longe ou sem tempo fica de fora', () {
    final fechado = lugarAberto('f', Categoria.bar, abre: 8, fecha: 12);
    // Uns 4 km
    final longe = lugarAberto('l', Categoria.turismo, passo: 36);
    expect(sortear([lugares[0], fechado]), isEmpty);
    expect(sortear([lugares[0], longe]), isEmpty);
    expect(ids(sortear([fechado, longe], quantas: 1)), isEmpty);
    expect(ids(sortear([longe], quantas: 1, km: 5)), ['l']);
    // Dois cinemas de duas horas não cabem em três
    expect(
      sortear([
        lugarAberto('c1', Categoria.cinema),
        lugarAberto('c2', Categoria.cinema, passo: 9),
      ]),
      isEmpty,
    );
  });

  test('espera um pouco quando o lugar está para abrir', () {
    final p = sortear([lugarAberto('b', Categoria.bar, abre: 19)], quantas: 1);
    expect(p.single.chegada.isBefore(emSaoPaulo(2026, 12, 27, 19)), isFalse);
  });

  test('o motivo é um fato, e sem costume nada se diz da pessoa', () {
    final paradas = sortear([lugares[2]], quantas: 1);
    String motivo(Tema? costume, [Parada? p]) => Surpresa(
      paradas: paradas,
      pedido: const PedidoDeSurpresa(),
      km: 3,
      transporte: Transporte.publico,
      modoDaPrimeira: Transporte.aPe,
      costume: costume,
    ).motivo(p ?? paradas.single);
    expect(
      motivo(Tema.bar),
      'Você costuma escolher bares; este é um ponto turístico.',
    );
    expect(motivo(null), isNot(contains('costuma')));
    final teatro = PontoInteresse(
      id: 't',
      nome: 'Teatro',
      categoria: Categoria.cinema,
      local: ondeEstou,
      temas: const ['teatro'],
    );
    expect(
      motivo(
        Tema.bar,
        Parada(lugar: teatro, chegada: tarde, saida: tarde, minutosAPe: 0),
      ),
      contains('um teatro'),
    );
  });

  test('o dia e o turno ditos viram o começo', () {
    final agora = DateTime(2026, 12, 27, 15);
    DateTime? inicio(String m, [DateTime? as_]) =>
        PedidoDeSurpresa.ler(m, as_ ?? agora).inicio;
    expect(inicio('me surpreenda'), isNull);
    expect(inicio('quero uma surpresa para hoje'), isNull);
    expect(
      inicio('quero uma surpresa para amanhã'),
      DateTime(2026, 12, 28, 14),
    );
    expect(inicio('me surpreenda amanhã à noite'), DateTime(2026, 12, 28, 19));
    expect(inicio('me surpreenda amanhã de manhã'), DateTime(2026, 12, 28, 10));
    expect(
      inicio('quero uma surpresa para mais tarde'),
      DateTime(2026, 12, 27, 19),
    );
    expect(inicio('surprise me tomorrow'), DateTime(2026, 12, 28, 14));
    expect(
      inicio('me surpreenda depois de amanhã'),
      DateTime(2026, 12, 29, 14),
    );
    expect(inicio('another surprise for tonight'), DateTime(2026, 12, 27, 19));
    expect(
      inicio('me surpreenda hoje à noite', DateTime(2026, 12, 27, 21)),
      isNull,
    );
  });

  final agora = DateTime(2026, 12, 27, 10);

  test('lê o que a pessoa não quer, e só isso', () {
    Set<Tema> sem(String frase) => PedidoDeSurpresa.ler(frase, agora).sem;
    const comida = {Tema.restaurante};
    for (final frase in [
      'Me surpreenda, mas sem restaurante',
      'me surpreenda sem nenhum restaurante',
      'sem restaurante me surpreenda',
      'não quero restaurante, me surpreenda',
      'me surpreenda com algo que não seja restaurante',
      'me surpreenda, menos restaurantes',
      'me surpreenda, nada de comida',
      'surprise me without restaurants',
      'surprise me, no restaurants please',
      "surprise me, I don't want a restaurant",
    ]) {
      expect(pedeSurpresa(frase), isTrue, reason: frase);
      expect(sem(frase), comida, reason: frase);
    }
    expect(sem('me surpreenda sem restaurante, bar ou balada'), {
      Tema.restaurante,
      Tema.bar,
      Tema.balada,
    });
    expect(sem('me surpreenda sem restaurante e sem museu'), {
      Tema.restaurante,
      Tema.museu,
    });
    expect(sem('me surpreenda sem comida japonesa'), {Tema.japonesa});
    for (final frase in [
      'me surpreenda',
      'me surpreenda no bar',
      'me surpreenda com pelo menos um bar',
      'não sei o que fazer, me surpreenda com um bar',
    ]) {
      expect(sem(frase), isEmpty, reason: frase);
    }
    expect(sem('me surpreenda sem restaurante, quero um bar'), comida);
  });

  test('entende outras formas de recusar', () {
    for (final (frase, tipos) in [
      ('me surpreenda, mas restaurante não', {Tema.restaurante}),
      ('quero um bar, restaurante não', {Tema.restaurante}),
      ('fora restaurante', {Tema.restaurante}),
      ('tira os restaurantes', {Tema.restaurante}),
      ('não estou a fim de restaurante', {Tema.restaurante}),
      ('não precisa ser restaurante', {Tema.restaurante}),
      ('não aguento mais restaurante', {Tema.restaurante}),
      ('não quero nem bar nem restaurante', {Tema.bar, Tema.restaurante}),
      ('nada que seja restaurante', {Tema.restaurante}),
      ('sem lugares para comer', {Tema.restaurante}),
      ('não quero lugar de comida', {Tema.restaurante}),
      ('odeio balada', {Tema.balada}),
      ('não curto muito bar', {Tema.bar}),
      ('skip the restaurants', {Tema.restaurante}),
      ('anything but restaurants', {Tema.restaurante}),
      ('I hate nightclubs', {Tema.balada}),
      ('nothing with food', {Tema.restaurante}),
      ('restaurants excluded', {Tema.restaurante}),
    ]) {
      expect(recusados(frase), tipos, reason: frase);
    }
    for (final frase in [
      'por que não um restaurante?',
      'why not a bar?',
      'quero comer fora',
      'um lugar sem barulho',
      'tem um bar, não?',
      'um bar não muito cheio',
      'mais ou menos um bar',
      'acabei de jantar',
    ]) {
      expect(recusados(frase), isEmpty, reason: frase);
    }
  });

  test('só um pedido desfaz a recusa; citar a palavra, não', () {
    Set<Tema> depois(String frase) => semNaConversa(['sem restaurante', frase]);
    for (final frase in [
      'me surpreenda, acabei de jantar',
      'já comi no restaurante',
      'algo para depois do jantar',
      'I just had dinner',
      'outra surpresa',
    ]) {
      expect(depois(frase), {Tema.restaurante}, reason: frase);
    }
    for (final frase in [
      'me surpreenda com um restaurante',
      'agora quero jantar',
      'pode ter restaurante',
      'por que não um restaurante?',
      'me surpreenda com comida japonesa',
      'surprise me with a restaurant',
    ]) {
      expect(depois(frase), isEmpty, reason: frase);
    }
    // O que o botão escreve na conversa se lê de volta
    for (final t in Tema.values) {
      final escrito = PedidoDeSurpresa(sem: {t}).porEscrito(agora);
      expect(semNaConversa([escrito]), {t}, reason: escrito);
    }
  });

  test('a recusa vale pelo tipo e pelo nome, e aparece por escrito', () {
    final pedido = PedidoDeSurpresa.ler('me surpreenda sem comida', agora);
    PontoInteresse lugar(String nome, Categoria categoria) => PontoInteresse(
      id: nome,
      nome: nome,
      categoria: categoria,
      local: ondeEstou,
    );
    expect(pedido.recusa(lugar('Cantina', Categoria.restaurante)), isTrue);
    expect(pedido.recusa(lugar('Restaurante e Bar', Categoria.bar)), isTrue);
    expect(pedido.recusa(lugar('Boteco', Categoria.bar)), isFalse);
    expect(pedido.porEscrito(agora), 'Me surpreenda, sem restaurantes');
    for (final outro in pedido.outrasTentativas(agora)) {
      expect(outro.sem, {Tema.restaurante});
    }
  });

  test('uma recusa sozinha só vale se não pedir outra coisa', () {
    for (final sim in [
      'sem restaurante',
      'mas eu pedi sem restaurante',
      'sem restaurante dessa vez',
      'já falei sem restaurante',
      'sem restaurante, tá?',
      'restaurante não',
      'não quero restaurante, por favor',
    ]) {
      expect(soRecusa(sim), isTrue, reason: sim);
    }
    for (final nao in [
      'sem restaurante, monte um roteiro com museu',
      'quero um bar',
      'tem cinema por perto?',
    ]) {
      expect(soRecusa(nao), isFalse, reason: nao);
    }
  });

  test('reconhece o pedido nas duas línguas, e só o pedido', () {
    for (final sim in [
      'Me surpreenda!',
      'me surpreende aí',
      'Surpreenda-me',
      'outra surpresa',
      'quero uma surpresa',
      'quero uma surpresa para hoje',
      'outra surpresa pra mim',
      'quero uma surpresa para depois de amanhã',
      'quero uma surpresa para a noite',
      'quero uma surpresa pra mais tarde',
      'another surprise for the day after tomorrow',
      'another surprise for later',
      'another surprise for tonight',
      'Surprise me',
      'another surprise, please',
      'me faça uma surpresa',
      'surpreende-me',
      'não sei o que fazer, me surpreenda',
      'não sei o que fazer hoje me surpreenda',
      'I want you to surprise me',
      // Erros comuns de digitação
      'me supreenda',
      'quero uma supresa',
      'suprise me',
    ]) {
      expect(pedeSurpresa(sim), isTrue, reason: sim);
    }
    for (final nao in [
      'esse bar me surpreendeu',
      'não me surpreenda',
      "don't surprise me",
      'quero fazer uma surpresa para a Ana',
      'quero uma surpresa para a Ana',
      'quero uma surpresa para hoje para a Ana',
      'another surprise for Ana',
      'um bar aberto',
      'não quero outra surpresa',
      'sem outra surpresa desagradável',
      'esse bar sempre me surpreende',
      'nada me surpreende',
      'quero uma surpresa de aniversário para minha mãe',
      "that doesn't surprise me",
      'that doesn’t surprise me',
      "it didn't surprise me",
      'nothing would surprise me',
    ]) {
      expect(pedeSurpresa(nao), isFalse, reason: nao);
    }
  });

  test('sem nada, oferece outro horário e uma distância maior', () {
    final agora = DateTime(2026, 12, 27, 20, 30);
    final [hora, longe] = const PedidoDeSurpresa().outrasTentativas(agora);
    expect(hora.inicio, DateTime(2026, 12, 28, 14));
    expect(hora.km, 3);
    expect(longe.km, PedidoDeSurpresa.kmMaximo);
    // A segunda tentativa continua mudando, e não volta ao mesmo pedido
    expect(
      hora.outrasTentativas(agora).first.inicio,
      DateTime(2026, 12, 28, 19),
    );
    expect(longe.outrasTentativas(agora), hasLength(1));
  });
}

const _tresHoras = Duration(hours: 3);
