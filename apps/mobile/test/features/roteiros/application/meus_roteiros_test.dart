import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

const _segunda = (ano: 2026, mes: 12, dia: 28);
const _saoPaulo = Cidade('São Paulo', 'SP', ondeEstou);
const _semEspaco = FalhaRoteiro('sem espaço');

void main() {
  late RoteirosFalsos aparelho;
  late RelogioParado relogio;
  late ProviderContainer container;
  late Result<LugaresProximos> perto;
  late List<Coordenada> procurou;
  late FiltroLugares filtro;
  late List<PontoInteresse> noMapa;
  Set<String>? favoritos = const {};
  bool Function(PontoInteresse)? novidade = (_) => true;
  var demonstracao = true;
  Cidade? cidade;

  final bar = lugarAberto('bar', Categoria.bar);
  final semSegunda = lugarAberto(
    'bar',
    Categoria.bar,
    dias: const [2, 3, 4, 5, 6, 7],
  );
  final outro = lugarAberto('outro', Categoria.bar, passo: 2);

  Result<LugaresProximos> achou(
    List<PontoInteresse> lugares, {
    bool ficticios = true,
  }) => Ok(
    LugaresProximos(
      lugares: lugares,
      atualizadoEm: noiteDeDomingo,
      demonstracao: ficticios,
    ),
  );
  MeusRoteiros roteiros() => container.read(meusRoteirosProvider.notifier);
  List<RoteiroAgendado>? visiveis() => container.read(roteirosVisiveisProvider);
  DiaEHora as(int hora, [Dia dia = _segunda]) =>
      (dia: dia, hora: hora, minuto: 0);
  String motivo(Result<Object?> r) => (r as Erro).falha.mensagem;

  void abrir() {
    container = ProviderContainer(
      overrides: [
        repositorioRoteirosProvider.overrideWithValue(aparelho),
        relogioProvider.overrideWithValue(relogio),
        contextoRoteirosProvider.overrideWith(
          (ref) => (
            filtro: filtro,
            demonstracao: demonstracao,
            cidade: cidade,
            noMapa: noMapa,
            gosto: (_) => 0,
          ),
        ),
        favoritosNosRoteirosProvider.overrideWithValue(() async => favoritos),
        novidadeNosRoteirosProvider.overrideWithValue(() async => novidade),
        lugaresPertoProvider.overrideWithValue((centro) async {
          procurou.add(centro);
          return perto;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(meusRoteirosProvider, (_, _) {});
  }

  setUp(() {
    aparelho = RoteirosFalsos();
    relogio = RelogioParado(noiteDeDomingo);
    perto = achou([bar, outro]);
    procurou = [];
    filtro = const FiltroLugares();
    noMapa = [bar, outro];
    demonstracao = true;
    cidade = null;
  });

  test('agenda, guarda a data do cálculo e continua ao reabrir', () async {
    cidade = _saoPaulo;
    abrir();
    final r = await roteiros().agendar(sugerir([bar]), as(19));
    final novo = (r as Ok<RoteiroAgendado>).valor;
    expect(novo.inicio, emSaoPaulo(2026, 12, 28, 19));
    expect(novo.calculadoEm, noiteDeDomingo);
    expect(novo.partida, _saoPaulo);
    expect(novo.ficticio, isTrue);
    expect(aparelho.guardados, [novo]);
    abrir();
    await pumpEventQueue();
    expect(visiveis(), [novo]);
  });

  test('o que não dá para marcar tem motivo e não grava nada', () async {
    noMapa = [semSegunda];
    abrir();
    final s = sugerir([semSegunda]);
    expect(motivo(await roteiros().agendar(s, as(19))), contains('aberto'));
    expect(
      motivo(
        await roteiros().agendar(s, as(19, (ano: 2026, mes: 12, dia: 26))),
      ),
      contains('já passou'),
    );
    expect(
      motivo(await roteiros().agendar(s, as(19, (ano: 2027, mes: 4, dia: 1)))),
      contains('90 dias'),
    );
    expect(aparelho.guardados, isEmpty);
    expect(visiveis(), isEmpty);
  });

  test(
    'dois não se sobrepõem, mas um pode começar quando outro acaba',
    () async {
      abrir();
      await roteiros().agendar(sugerir([bar]), as(19));
      final choque = await roteiros().agendar(sugerir([bar]), (
        dia: _segunda,
        hora: 19,
        minuto: 30,
      ));
      expect(motivo(choque), contains('28/12/2026, das 19:00 às 20:00'));
      expect(aparelho.guardados, hasLength(1));
      expect(
        await roteiros().agendar(sugerir([bar]), as(20)),
        isA<Ok<RoteiroAgendado>>(),
      );
      expect(aparelho.guardados, hasLength(2));
    },
  );

  test('pedidos ao mesmo tempo também não se sobrepõem', () async {
    abrir();
    final espera = aparelho.espera = Completer<void>();
    final um = roteiros().agendar(sugerir([bar]), as(19));
    final dois = roteiros().agendar(sugerir([bar]), as(19));
    espera.complete();
    expect(await um, isA<Ok<RoteiroAgendado>>());
    expect(await dois, isA<Erro<RoteiroAgendado>>());
    expect(aparelho.guardados, hasLength(1));
  });

  test('reagendar confere de novo, em volta da primeira parada', () async {
    final antes = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
    aparelho.guardados = [antes];
    perto = achou([semSegunda, outro]);
    abrir();
    relogio.hora = emSaoPaulo(2026, 12, 28, 10);
    // Passa por cima do próprio horário sem acusar choque
    final mesmo = await roteiros().reagendar(
      '1',
      as(19, (ano: 2026, mes: 12, dia: 29)),
    );
    expect(mesmo, isA<Ok<RoteiroAgendado>>());
    expect(procurou, [bar.local]);

    final r = await roteiros().reagendar('1', as(19));
    final novo = (r as Ok<RoteiroAgendado>).valor;
    expect(novo.id, '1');
    expect(novo.paradas.single.lugar, outro);
    expect(novo.paradas.single.trocada, isTrue);
    expect(novo.calculadoEm, relogio.hora);
    expect(aparelho.guardados, [novo]);
  });

  test('reagendar que não dá certo deixa tudo como estava', () async {
    final antes = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
    final depois = marcado('2', emSaoPaulo(2026, 12, 30, 19), [bar]);
    aparelho.guardados = [antes, depois];
    abrir();
    expect(
      motivo(
        await roteiros().reagendar('1', as(19, (ano: 2026, mes: 12, dia: 30))),
      ),
      contains('já tem um roteiro'),
    );
    perto = achou([semSegunda]);
    expect(motivo(await roteiros().reagendar('1', as(19))), contains('aberto'));
    perto = const Erro(FalhaLugares('Sem conexão.'));
    expect(
      motivo(await roteiros().reagendar('1', as(19))),
      'Sem conexão. O roteiro continua como estava.',
    );
    expect(await roteiros().reagendar('3', as(19)), isA<Erro<Object?>>());
    expect(aparelho.guardados, [antes, depois]);
    expect(visiveis(), [antes, depois]);
  });

  test('se o fuso do lugar mudou, a hora escolhida vale no novo', () async {
    aparelho.guardados = [
      marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]),
    ];
    // Entrou o horário de verão
    perto = achou([lugarAberto('bar', Categoria.bar, fuso: -120)]);
    abrir();
    final r = await roteiros().reagendar('1', as(19));
    final novo = (r as Ok<RoteiroAgendado>).valor;
    expect(novo.fusoMinutos, -120);
    expect(novo.inicio, DateTime.utc(2026, 12, 28, 21));
  });

  test('o roteiro não muda sozinho quando o lugar muda', () async {
    final antes = marcado('1', emSaoPaulo(2026, 12, 28, 19), [bar]);
    aparelho.guardados = [antes];
    abrir();
    await pumpEventQueue();
    noMapa = [semSegunda];
    perto = achou([semSegunda]);
    container.invalidate(contextoRoteirosProvider);
    await pumpEventQueue();
    expect(visiveis(), [antes]);
    expect(aparelho.guardados, [antes]);
  });

  test('esconder adultos e reagendar troca o lugar', () async {
    final adulto = lugarAberto('adulto', Categoria.bar, adulto: true);
    aparelho.guardados = [
      marcado('1', emSaoPaulo(2026, 12, 29, 19), [adulto]),
    ];
    perto = achou([adulto, outro]);
    abrir();
    final r = await roteiros().reagendar('1', as(19));
    expect((r as Ok<RoteiroAgendado>).valor.paradas.single.lugar, outro);
  });

  test(
    'voltar ao dia de antes traz de volta a parada que tinha saído',
    () async {
      final cinema = lugarAberto('cinema', Categoria.cinema, passo: 3);
      perto = achou([semSegunda, cinema]);
      final terca = emSaoPaulo(2026, 12, 29, 19);
      aparelho.guardados = [
        marcado('1', terca, [cinema, semSegunda]),
      ];
      abrir();
      final menor = await roteiros().reagendar('1', as(19));
      expect((menor as Ok<RoteiroAgendado>).valor.paradas, hasLength(1));
      expect(menor.valor.retiradas, 1);
      final inteiro = await roteiros().reagendar(
        '1',
        as(19, (ano: 2026, mes: 12, dia: 29)),
      );
      final r = (inteiro as Ok<RoteiroAgendado>).valor;
      expect([for (final p in r.paradas) p.lugar.id], ['cinema', 'bar']);
      expect(r.retiradas, 0);
    },
  );

  test('lugar de demonstração não entra num roteiro real', () async {
    demonstracao = false;
    final real = marcado('1', emSaoPaulo(2026, 12, 29, 19), [
      bar,
    ], ficticio: false);
    aparelho.guardados = [real];
    perto = achou([semSegunda, outro]);
    abrir();
    final r = await roteiros().reagendar('1', as(19));
    expect(motivo(r), contains('continua como estava'));
    expect(aparelho.guardados, [real]);
    perto = achou([semSegunda, outro], ficticios: false);
    expect(await roteiros().reagendar('1', as(19)), isA<Ok<RoteiroAgendado>>());
  });

  test('apagar tira só aquele; se não gravar, nada muda', () async {
    final um = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
    final dois = marcado('2', emSaoPaulo(2026, 12, 28, 19), [bar]);
    aparelho.guardados = [um, dois];
    abrir();
    await pumpEventQueue();
    expect(visiveis(), [dois, um]);
    aparelho.falha = _semEspaco;
    expect(motivo(await roteiros().apagar('1')), 'sem espaço');
    expect(visiveis(), [dois, um]);
    aparelho.falha = null;
    await roteiros().apagar('1');
    expect(visiveis(), [dois]);
    expect(aparelho.guardados, [dois]);
  });

  test('sem gravar, o novo não aparece como marcado', () async {
    abrir();
    await pumpEventQueue();
    aparelho.falha = _semEspaco;
    expect(
      await roteiros().agendar(sugerir([bar]), as(19)),
      const Erro<RoteiroAgendado>(_semEspaco),
    );
    expect(visiveis(), isEmpty);
  });

  test('sem conseguir ler, não grava por cima; tentar de novo lê', () async {
    final um = marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar]);
    aparelho
      ..guardados = [um]
      ..falha = _semEspaco;
    abrir();
    await pumpEventQueue();
    expect(visiveis(), isNull);
    aparelho.falha = null;
    expect(
      await roteiros().agendar(sugerir([bar]), as(19)),
      isA<Erro<RoteiroAgendado>>(),
    );
    expect(await roteiros().apagar('1'), isA<Erro<void>>());
    expect(aparelho.guardados, [um]);
    await roteiros().tentarDeNovo();
    expect(visiveis(), [um]);
  });

  test('demonstração e real não se misturam nem se chocam', () async {
    final real = marcado('1', emSaoPaulo(2026, 12, 28, 19), [
      bar,
    ], ficticio: false);
    aparelho.guardados = [real];
    abrir();
    await pumpEventQueue();
    expect(visiveis(), isEmpty);
    expect(
      await roteiros().agendar(sugerir([bar]), as(19)),
      isA<Ok<RoteiroAgendado>>(),
    );
    expect(aparelho.guardados, hasLength(2));
    demonstracao = false;
    container.invalidate(contextoRoteirosProvider);
    expect(visiveis(), [real]);
  });

  test('reagendar uma surpresa só troca por novidade', () async {
    final novo = lugarAberto('novo', Categoria.bar, passo: 9);
    perto = achou([semSegunda, outro, novo]);
    novidade = (l) => l.id != 'outro';
    aparelho = RoteirosFalsos([
      marcado(
        '1',
        emSaoPaulo(2026, 12, 29, 19),
        [bar],
        favoritos: false,
        surpresa: true,
      ),
    ]);
    abrir();
    final r = await roteiros().reagendar('1', as(19));
    final marcou = (r as Ok<RoteiroAgendado>).valor;
    expect(marcou.paradas.single.lugar.id, 'novo');
    expect(marcou.surpresa, isTrue);

    novidade = null;
    expect(
      motivo(await roteiros().reagendar('1', as(20))),
      contains('Nada foi alterado'),
    );
  });

  test('reagendar mantém a resposta sobre os favoritos', () async {
    final fav = lugarAberto('fav', Categoria.bar, passo: 1);
    favoritos = {'fav'};
    perto = achou([semSegunda, fav, outro]);
    for (final (usar, esperado) in [(false, 'outro'), (true, 'fav')]) {
      aparelho = RoteirosFalsos([
        marcado('1', emSaoPaulo(2026, 12, 29, 19), [bar], favoritos: usar),
      ]);
      abrir();
      final r = await roteiros().reagendar('1', as(19));
      final novo = (r as Ok<RoteiroAgendado>).valor;
      expect(novo.paradas.single.lugar.id, esperado);
      expect(novo.favoritos, usar);
    }

    // Sem abri-los, não dá para cumprir a resposta
    favoritos = null;
    final antes = aparelho.guardados;
    expect(
      motivo(await roteiros().reagendar('1', as(20))),
      contains('favoritos'),
    );
    expect(aparelho.guardados, antes);
    favoritos = const {};
  });
}
