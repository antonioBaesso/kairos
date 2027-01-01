import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/calcular.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

/// Segunda-feira, 19h.
final _segunda = emSaoPaulo(2026, 12, 28, 19);
const _semSegunda = [2, 3, 4, 5, 6, 7];

void main() {
  Result<Calculado> calcular(
    RoteiroSugerido r,
    List<PontoInteresse> lugares, {
    DateTime? inicio,
    Cidade? partida,
    FiltroLugares filtro = const FiltroLugares(),
    double? Function(PontoInteresse)? gosto,
    Set<String> favoritos = const {},
    bool semFavorito = false,
  }) => calcularPara(
    inicio ?? _segunda,
    r,
    partida: partida,
    arredores: Arredores(
      lugares: lugares,
      filtro: filtro,
      gosto: gosto ?? (_) => 0,
      favorito: (l) => favoritos.contains(l.id),
    ),
    semFavorito: semFavorito,
  );
  Calculado ok(Result<Calculado> r) => (r as Ok<Calculado>).valor;
  List<String> ids(Result<Calculado> r) => [
    for (final p in ok(r).paradas) p.lugar.id,
  ];

  final bar = lugarAberto('bar', Categoria.bar);
  final jantar = lugarAberto('jantar', Categoria.restaurante, passo: 1);

  test('aberto no novo dia: as mesmas paradas, com as horas de lá', () {
    final r = ok(calcular(sugerir([jantar, bar]), [bar, jantar]));
    expect([for (final p in r.paradas) p.lugar], [jantar, bar]);
    expect(r.paradas.first.chegada, _segunda);
    expect(r.paradas.first.saida, emSaoPaulo(2026, 12, 28, 20));
    // O intervalo entre as paradas é o do roteiro original
    expect(r.paradas.last.chegada, emSaoPaulo(2026, 12, 28, 20, 15));
    expect(r.paradas.every((p) => !p.trocada), isTrue);
    expect(r.retiradas, 0);
  });

  group('quem fecha no novo dia, com a resposta sobre favoritos', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final perto = lugarAberto('perto', Categoria.bar, passo: 1);
    final fav = lugarAberto('fav', Categoria.cinema, passo: 3);
    const favoritos = {'fechado', 'fav'};
    Result<Calculado> com(
      bool? usar,
      List<PontoInteresse> lugares, {
      bool semFavorito = false,
    }) => calcular(
      sugerir([fechado], favoritos: usar),
      lugares,
      favoritos: favoritos,
      semFavorito: semFavorito,
    );

    test('usar: outro favorito entra antes de um lugar comum', () {
      expect(ids(com(true, [perto, fav])), ['fav']);
      expect(ids(com(null, [perto, fav])), ['perto']);
    });

    test('usar: sem outro favorito, avisa em vez de trocar', () {
      expect(
        (com(true, [perto]) as Erro<Calculado>).falha,
        isA<SemFavoritoNoDia>(),
      );
      expect(ids(com(true, [perto], semFavorito: true)), ['perto']);
    });

    test('não usar: um favorito não entra no lugar', () {
      expect(ids(com(false, [fav, perto])), ['perto']);
      expect(com(false, [fav]), isA<Erro<Calculado>>());
    });
  });

  test('fechado no novo dia dá lugar a outro do mesmo tipo', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final lugares = [
      fechado,
      jantar,
      lugarAberto('cinema', Categoria.cinema, passo: 2),
      lugarAberto('outro bar', Categoria.bar, passo: 4),
    ];
    final r = calcular(sugerir([jantar, fechado]), lugares);
    expect(ids(r), ['jantar', 'outro bar']);
    expect([for (final p in ok(r).paradas) p.trocada], [false, true]);

    // No domingo ele abre, e fica
    final domingo = emSaoPaulo(2027, 1, 3, 19);
    expect(
      ids(calcular(sugerir([jantar, fechado]), lugares, inicio: domingo)),
      ['jantar', 'fechado'],
    );
  });

  test('sem outro do mesmo tipo, só entra um tipo que o pedido aceita', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final cinema = lugarAberto('cinema', Categoria.cinema, passo: 2);
    expect(ids(calcular(sugerir([fechado]), [fechado, cinema])), ['cinema']);
    final soBar = sugerir(
      [jantar, fechado],
      tipos: {Categoria.bar, Categoria.restaurante},
    );
    final r = calcular(soBar, [jantar, fechado, cinema]);
    expect(ids(r), ['jantar']);
    expect(ok(r).retiradas, 1);
  });

  test('se a primeira sai, as outras começam na hora, sem atraso', () {
    final museu = lugarAberto('museu', Categoria.turismo, dias: _semSegunda);
    final cinema = lugarAberto('cinema', Categoria.cinema, passo: 1);
    final r = ok(
      calcular(
        sugerir([museu, bar, cinema], tipos: {Categoria.bar, Categoria.cinema}),
        [museu, bar, cinema],
      ),
    );
    expect(
      [for (final p in r.paradas) (p.lugar.id, p.chegada)],
      [
        ('bar', _segunda),
        ('cinema', _segunda.add(const Duration(minutes: 75))),
      ],
    );
    expect(r.retiradas, 1);
  });

  test('sem nada aberto, recusa e diz o motivo', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final r = calcular(sugerir([fechado]), [fechado]);
    expect(
      (r as Erro<Calculado>).falha.mensagem,
      contains('estará aberto nesse dia'),
    );
  });

  test('fecha no meio da visita é fechado; abre logo depois, espera', () {
    final fechaCedo = lugarAberto('cedo', Categoria.bar, abre: 12, fecha: 19);
    expect(
      calcular(sugerir([fechaCedo]), [
        fechaCedo,
      ], inicio: emSaoPaulo(2026, 12, 28, 18, 30)),
      isA<Erro<Calculado>>(),
    );
    final abreAs20 = lugarAberto('tarde', Categoria.bar, abre: 20);
    expect(
      ok(calcular(sugerir([abreAs20]), [abreAs20])).paradas.single.chegada,
      emSaoPaulo(2026, 12, 28, 20),
    );
  });

  test('vale o horário mais novo, e não o de quando foi sugerido', () {
    final agoraFecha = lugarAberto('bar', Categoria.bar, dias: _semSegunda);
    expect(calcular(sugerir([bar]), [agoraFecha]), isA<Erro<Calculado>>());
  });

  test('sem horário informado, só na hora em que o tipo costuma abrir', () {
    const museu = PontoInteresse(
      id: 'museu',
      nome: 'Museu',
      categoria: Categoria.turismo,
      local: ondeEstou,
      fusoMinutos: -180,
    );
    expect(calcular(sugerir([museu]), [museu]), isA<Erro<Calculado>>());
    final manha = emSaoPaulo(2026, 12, 28, 10);
    expect(ids(calcular(sugerir([museu]), [museu], inicio: manha)), ['museu']);
  });

  test('passa da meia-noite e vira o ano', () {
    final balada = lugarAberto(
      'balada',
      Categoria.balada,
      dias: const [4],
      abre: 23,
      fecha: 29,
    );
    final bar = lugarAberto('bar', Categoria.bar, fecha: 26, passo: 1);
    // 31/12/2026 é quinta; a balada de quinta vai até as 5h de sexta
    final r = ok(
      calcular(sugerir([bar, balada]), [
        bar,
        balada,
      ], inicio: emSaoPaulo(2026, 12, 31, 23, 30)),
    );
    expect([for (final p in r.paradas) p.lugar.id], ['bar', 'balada']);
    expect(r.paradas.last.chegada, emSaoPaulo(2027, 1, 1, 0, 45));
    expect(r.paradas.last.saida, emSaoPaulo(2027, 1, 1, 1, 45));
  });

  test('o adulto escondido sai, e outro escondido não entra', () {
    final adulto = lugarAberto('adulto', Categoria.balada, adulto: true);
    final outro = lugarAberto('outro', Categoria.balada, adulto: true);
    final livre = lugarAberto('livre', Categoria.balada, passo: 3);
    final lugares = [adulto, outro, livre];
    expect(ids(calcular(sugerir([adulto]), lugares)), ['livre']);
    expect(
      ids(
        calcular(
          sugerir([adulto]),
          lugares,
          filtro: const FiltroLugares(adultos: true),
        ),
      ),
      ['adulto'],
    );
  });

  test('não troca por algo recusado, repetido ou longe', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final outro = lugarAberto('outro', Categoria.bar, passo: 2);
    final longe = lugarAberto('longe', Categoria.bar, passo: 40);
    expect(
      calcular(sugerir([fechado]), [fechado, outro], gosto: (_) => null),
      isA<Erro<Calculado>>(),
    );
    expect(
      calcular(sugerir([fechado]), [fechado, longe]),
      isA<Erro<Calculado>>(),
    );
    final r = calcular(sugerir([bar, fechado]), [bar, fechado]);
    expect(ids(r), ['bar']);
    expect(ok(r).retiradas, 1);
  });

  test('prefere o que a pessoa gosta ao que está um pouco mais perto', () {
    final fechado = lugarAberto('fechado', Categoria.bar, dias: _semSegunda);
    final perto = lugarAberto('perto', Categoria.bar, passo: 1);
    final preferido = lugarAberto('preferido', Categoria.bar, passo: 3);
    expect(
      ids(
        calcular(sugerir([fechado]), [
          fechado,
          perto,
          preferido,
        ], gosto: (l) => l.id == 'preferido' ? 3 : 0),
      ),
      ['preferido'],
    );
  });

  test('da cidade conta o caminho; de onde a pessoa estava, não', () {
    final parada = lugarAberto('bar', Categoria.bar, passo: 20);
    const cidade = Cidade('São Paulo', 'SP', ondeEstou);
    Duration caminho(Transporte t, Cidade? partida) => ok(
      calcular(sugerir([parada], transporte: t), [parada], partida: partida),
    ).paradas.single.chegada.difference(_segunda);
    expect(caminho(Transporte.aPe, null), Duration.zero);
    final aPe = caminho(Transporte.aPe, cidade);
    final publico = caminho(Transporte.publico, cidade);
    final carro = caminho(Transporte.carro, cidade);
    expect(aPe, greaterThan(publico));
    expect(publico, greaterThan(carro));
    expect(carro, greaterThan(Duration.zero));
  });

  test('do plano da IA vêm os tipos, o transporte e o alcance', () {
    final longe = PontoInteresse(
      id: 'longe',
      nome: 'Longe',
      categoria: Categoria.cinema,
      local: Coordenada(ondeEstou.lat + 0.05, ondeEstou.lng),
    );
    ParadaDoPlano parada(PontoInteresse l, Transporte modo) => ParadaDoPlano(
      lugar: l,
      chegada: _segunda,
      saida: _segunda.add(const Duration(hours: 1)),
      motivo: '',
      trajeto: Trajeto(modo: modo, saida: _segunda, chegada: _segunda),
    );
    final r = RoteiroSugerido.doPlano(
      Plano(
        texto: '',
        paradas: [
          parada(bar, Transporte.aPe),
          parada(longe, Transporte.publico),
        ],
      ),
    );
    expect(r.transporte, Transporte.publico);
    expect(r.tipos, {Categoria.bar, Categoria.cinema});
    expect(r.km, 6);
    expect(r.visitas, hasLength(2));
  });
}
