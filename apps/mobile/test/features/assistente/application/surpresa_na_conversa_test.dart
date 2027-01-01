import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/application/surpreender.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/surpresa.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final bar2 = lugarAberto('bar2', Categoria.bar, passo: 3);
  final vista = lugarAberto('vista', Categoria.turismo, passo: 6);
  final vista2 = lugarAberto('vista2', Categoria.turismo, passo: 9);
  final comida = lugarAberto('comida', Categoria.restaurante, passo: 12);

  late PlanejadorFalso planejador;
  late AssistenteFalso assistente;
  late MemoriaFalsa memoria;
  late List<PontoInteresse>? guardados;
  late List<PontoInteresse> noMapa;
  late Result<List<PontoInteresse>> longe;
  late List<int> procurou;
  late List<int> pulou;
  late RelogioParado relogio;
  late ProviderContainer container;
  Coordenada? centro;

  Conversa conversa() => container.read(conversaProvider.notifier);
  Fala ultima() => container.read(conversaProvider).falas.last;
  Surpresa surpresa() => (ultima() as FalaDaSurpresa).surpresa;
  Set<String> ids() => {for (final p in surpresa().paradas) p.lugar.id};

  void abrir() {
    container = ProviderContainer(
      overrides: [
        assistenteProvider.overrideWithValue(assistente),
        planejadorProvider.overrideWithValue(planejador),
        repositorioMemoriaProvider.overrideWithValue(memoria),
        aleatorioProvider.overrideWithValue(const AcasoFixo(0)),
        lugaresGuardadosProvider.overrideWithValue(() async => guardados),
        buscaMaisLongeProvider.overrideWithValue((_, km, {alemDe = 0}) async {
          procurou.add(km);
          pulou.add(alemDe);
          return longe;
        }),
        noMapaProvider.overrideWithValue((
          centro: centro,
          cidade: null,
          lugares: noMapa,
          demonstracao: false,
        )),
        relogioProvider.overrideWithValue(relogio),
      ],
    );
    addTearDown(container.dispose);
    container.listen(conversaProvider, (_, _) {});
  }

  setUp(() {
    planejador = PlanejadorFalso();
    assistente = AssistenteFalso();
    memoria = MemoriaFalsa();
    guardados = const [];
    noMapa = [bar, bar2, vista, vista2, comida];
    longe = const Ok([]);
    procurou = [];
    pulou = [];
    centro = ondeEstou;
    relogio = RelogioParado(noiteDeDomingo);
  });

  test('sem histórico, deixa de fora favoritos e lugares de viagens', () async {
    guardados = [bar, vista];
    abrir();
    await conversa().surpreender();
    expect(ids(), hasLength(2));
    expect(ids(), isNot(contains('bar')));
    expect(ids(), isNot(contains('vista')));
    expect(surpresa().costume, isNull);
    expect(procurou, isEmpty);
  });

  test('o mesmo lugar com outro id também é conhecido', () async {
    guardados = [
      PontoInteresse(
        id: 'outro-id',
        nome: 'LUGAR BAR',
        categoria: Categoria.bar,
        local: bar.local,
      ),
    ];
    noMapa = [bar];
    abrir();
    await conversa().surpreender();
    expect(ultima(), isA<FalaSemSurpresa>());
  });

  test('com histórico, evita o costume; abaixo do limite, não', () async {
    memoria = MemoriaFalsa(const Memoria(escolhas: {Tema.bar: 3}));
    abrir();
    await conversa().surpreender();
    for (final p in surpresa().paradas) {
      expect(p.lugar.categoria, isNot(Categoria.bar));
      expect(surpresa().motivo(p), startsWith('Você costuma escolher bares;'));
    }

    memoria = MemoriaFalsa(const Memoria(escolhas: {Tema.bar: 2}));
    noMapa = [bar, bar2];
    abrir();
    await conversa().surpreender();
    expect(ids(), {'bar', 'bar2'});
    expect(surpresa().costume, isNull);
  });

  test('o que a pessoa disse não gostar também fica de fora', () async {
    memoria = MemoriaFalsa(const Memoria(gostos: ['não gosta de bares']));
    noMapa = [bar, bar2];
    abrir();
    await conversa().surpreender();
    expect(ultima(), isA<FalaSemSurpresa>());
  });

  test('"outra surpresa" muda os lugares enquanto houver', () async {
    noMapa = [bar, bar2, vista, vista2];
    abrir();
    await conversa().surpreender();
    final primeira = ids();
    await conversa().perguntar('outra surpresa');
    expect(ids().intersection(primeira), isEmpty);
    await conversa().surpreender();
    expect(ultima(), isA<FalaSemSurpresa>());
  });

  test('sem nada perto, procura uma vez até 5 km e diz isso', () async {
    noMapa = [];
    longe = Ok([
      lugarAberto('l1', Categoria.bar, passo: 30),
      lugarAberto('l2', Categoria.turismo, passo: 34),
    ]);
    abrir();
    await conversa().surpreender();
    expect(procurou, [5]);
    expect(surpresa().km, 5);
    expect(ids(), {'l1', 'l2'});
  });

  test('quem costuma ir a pontos turísticos não vê nenhum', () async {
    memoria = MemoriaFalsa(const Memoria(escolhas: {Tema.atracao: 3}));
    noMapa = [vista, vista2, bar];
    abrir();
    await conversa().surpreender();
    expect(ids(), {'bar'});
  });

  test('ampliar pede só o que o mapa não tem, e junta os dois', () async {
    noMapa = [vista];
    longe = Ok([lugarAberto('l1', Categoria.bar, passo: 30)]);
    abrir();
    await conversa().surpreender();
    expect(pulou, [3]);
    expect(ids(), {'vista', 'l1'});
    expect(surpresa().km, 5);
  });

  test('com o mapa vazio, achar perto não conta como ir mais longe', () async {
    noMapa = [];
    longe = Ok([bar, vista]);
    abrir();
    await conversa().surpreender();
    expect(pulou, [0]);
    expect(surpresa().km, 3);
  });

  test('o botão com horário que já passou vale para agora', () async {
    abrir();
    await conversa().surpreender(
      PedidoDeSurpresa(
        inicio: noiteDeDomingo.subtract(const Duration(minutes: 1)),
      ),
    );
    final falas = container.read(conversaProvider).falas;
    expect((falas.first as FalaDaPessoa).texto, 'Me surpreenda');
    expect(ids(), hasLength(2));
  });

  test('em outra cidade ou depois de recomeçar, não repete', () async {
    noMapa = [bar, vista, bar2, vista2];
    abrir();
    await conversa().surpreender();
    final primeira = ids();
    container.invalidate(conversaProvider);
    expect(container.read(conversaProvider).falas, isEmpty);
    await conversa().surpreender();
    expect(ids().intersection(primeira), isEmpty);
  });

  test('com 600 lugares, responde sem travar a tela', () async {
    noMapa = [
      for (var i = 0; i < 600; i++)
        lugarAberto('$i', Categoria.cinema, passo: i % 24),
    ];
    longe = Ok(noMapa);
    abrir();
    final tempo = Stopwatch()..start();
    await conversa().surpreender();
    expect(surpresa().paradas, hasLength(1));
    expect(tempo.elapsed, lessThan(const Duration(seconds: 3)));
  });

  test('se só cabe um e ele está perto, não diz que foi longe', () async {
    noMapa = [vista];
    longe = Ok([vista]);
    abrir();
    await conversa().surpreender();
    expect(ids(), {'vista'});
    expect(surpresa().km, 3);
  });

  test('nada nem mais longe: não usa um conhecido como consolo', () async {
    guardados = [bar];
    memoria = MemoriaFalsa(const Memoria(escolhas: {Tema.restaurante: 9}));
    noMapa = [bar, comida];
    longe = Ok([bar, comida]);
    abrir();
    await conversa().surpreender();
    expect(procurou, [5]);
    expect(ultima(), isA<FalaSemSurpresa>());
  });

  test('a pessoa pode pedir outro horário ou mais distância', () async {
    noMapa = [lugarAberto('cedo', Categoria.turismo, abre: 9, fecha: 18)];
    longe = Ok(noMapa);
    abrir();
    await conversa().surpreender();
    expect(ultima(), isA<FalaSemSurpresa>());
    final amanha = emSaoPaulo(2026, 12, 28, 14);
    await conversa().surpreender(PedidoDeSurpresa(inicio: amanha));
    expect(ids(), {'cedo'});
    expect(surpresa().paradas.first.chegada.isBefore(amanha), isFalse);

    longe = Ok([lugarAberto('longe', Categoria.bar, passo: 70)]);
    await conversa().surpreender(const PedidoDeSurpresa(km: 10));
    expect(procurou.last, 10);
    expect(ids(), {'longe'});
  });

  test('ver uma surpresa não muda a memória, nem pedir no chat', () async {
    const antes = Memoria(escolhas: {Tema.cinema: 1});
    memoria = MemoriaFalsa(antes);
    abrir();
    await conversa().surpreender();
    await conversa().perguntar('me surpreenda com um cinema');
    expect(memoria.guardada, same(antes));
  });

  test('não passa pela inteligência artificial nem pelos favoritos', () async {
    guardados = [bar];
    abrir();
    await conversa().perguntar('Me surpreenda');
    expect(planejador.pedidos, isEmpty);
    expect(assistente.perguntas, isEmpty);
    expect(container.read(conversaProvider).falas, hasLength(2));
    expect(ultima(), isA<FalaDaSurpresa>());
  });

  test('sem restaurante é sem restaurante, e continua valendo', () async {
    noMapa = [bar, vista, comida];
    abrir();
    await conversa().perguntar('me supreenda mas sem restaurante');
    expect(planejador.pedidos, isEmpty);
    expect(ids(), {'bar', 'vista'});

    // O botão e "outra surpresa" não esquecem o que ela disse
    await conversa().surpreender();
    expect(ultima(), isA<FalaSemSurpresa>());
    await conversa().perguntar('outra surpresa');
    expect(ultima(), isA<FalaSemSurpresa>());

    // Até ela pedir um
    await conversa().perguntar('me surpreenda com um restaurante');
    expect(ids(), {'comida'});
  });

  test('a recusa vale mesmo dita antes, ou no meio da conversa', () async {
    noMapa = [bar, vista, comida, bar2, vista2];
    abrir();
    await conversa().perguntar('não quero restaurante');
    await conversa().surpreender();
    expect(ids(), isNot(contains('comida')));

    abrir();
    await conversa().surpreender(const PedidoDeSurpresa(sem: {Tema.bar}));
    await conversa().perguntar('o que tem de bom aqui?');
    await conversa().perguntar('sem restaurante');
    await conversa().surpreender();
    final pedido = container
        .read(conversaProvider)
        .falas
        .whereType<FalaDaPessoa>()
        .last
        .surpresa;
    expect(pedido!.sem, {Tema.bar, Tema.restaurante});
  });

  test('"sem restaurante" depois da surpresa a refaz', () async {
    noMapa = [comida, vista, bar2, bar];
    abrir();
    await conversa().surpreender();
    expect(ids(), contains('comida'));
    noMapa = [comida, vista, bar2, bar, vista2];
    await conversa().perguntar('eu pedi sem restaurante');
    expect(planejador.pedidos, isEmpty);
    expect(ids(), isNot(contains('comida')));
  });

  test('sem abrir os guardados, avisa; tentar de novo refaz', () async {
    guardados = null;
    abrir();
    await conversa().surpreender();
    expect(ultima(), isA<FalaComFalha>());
    guardados = [bar];
    await conversa().tentarDeNovo();
    expect(ids(), isNot(contains('bar')));
    expect(container.read(conversaProvider).falas, hasLength(2));
  });

  test('sem local ou sem rede para ir mais longe, explica', () async {
    centro = null;
    abrir();
    await conversa().surpreender();
    expect((ultima() as FalaComFalha).falha.mensagem, contains('onde você'));

    centro = ondeEstou;
    noMapa = [];
    longe = Erro(FalhaMemoria());
    abrir();
    await conversa().surpreender();
    expect(ultima(), isA<FalaComFalha>());

    // Com um lugar perto, a falta de rede não impede a surpresa
    noMapa = [vista];
    abrir();
    await conversa().surpreender();
    expect(ids(), {'vista'});
    expect(surpresa().km, 3);
  });
}
