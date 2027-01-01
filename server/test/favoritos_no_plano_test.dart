import 'package:server/application/planejar.dart';
import 'package:server/core/result.dart';
import 'package:server/data/trajetos_estimados.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/domain/planejador.dart';
import 'package:test/test.dart';

import 'apoio_planejar.dart';

void main() {
  late ModeloFalso modelo;
  late BuscaFalsa busca;
  setUp(() {
    modelo = ModeloFalso();
    busca = BuscaFalsa();
  });

  Etapa etapa(int hora, {String? manter}) => Etapa(
    tipo: TipoEtapa.restaurante,
    chegada: as(hora),
    minutos: 60,
    manter: manter,
  );

  Future<Plano> planejar(
    Favoritos favoritos, {
    List<Etapa>? etapas,
    bool temRoteiro = false,
  }) async {
    modelo.entendido = Entendido(
      acao: Acao.roteiro,
      etapas: etapas ?? [etapa(20)],
      aprendidos: [(texto: 'gosta de sushi', sensivel: false)],
    );
    final r =
        await Planejar(
          planejador: modelo,
          busca: busca,
          trajetos: {
            for (final t in Transporte.values) t: TrajetosEstimados(t),
          },
        )(
          PedidoDePlano(
            mensagem: 'algo diferente',
            centro: casa,
            momento: Momento(agora, -180),
            transporte: Transporte.carro,
            temRoteiro: temRoteiro,
            favoritos: favoritos,
          ),
        );
    return (r as Ok<Plano?>).valor!;
  }

  List<String> ids(Plano p) => [for (final x in p.paradas) x.ponto.id];

  test('pergunta só quando um favorito cabe, antes de escolher', () async {
    busca.devolve = [
      [lugar('a'), lugar('fav')],
    ];
    final plano = await planejar(const Favoritos(ids: {'fav'}));
    expect(plano.favoritos, SobreFavoritos.perguntar);
    expect(plano.paradas, isEmpty);
    expect(plano.aprendidos, isEmpty, reason: 'o pedido volta inteiro');
    expect(modelo.vistos, isNull);

    for (final ids in [
      <String>{},
      {'longe'},
    ]) {
      final sem = await planejar(Favoritos(ids: ids));
      expect(sem.favoritos, isNull);
      expect(sem.paradas, hasLength(1));
    }
  });

  test('fechado, adulto escondido ou fora do pedido não conta', () async {
    for (final fav in [
      lugar('fav', horario: aberto(9, 18)),
      lugar('fav', adulto: true),
      lugar('fav', combina: false),
    ]) {
      busca.devolve = [
        [lugar('a'), fav],
      ];
      final plano = await planejar(const Favoritos(ids: {'fav'}));
      expect(plano.favoritos, isNull);
      expect(ids(plano), ['a']);
    }
  });

  test('usar: o favorito vem primeiro, e o modelo só vê favoritos', () async {
    modelo.montagem = (
      texto: '',
      escolhas: [(etapa: 0, id: 'a', motivo: 'Prefiro este.')],
    );
    busca.devolve = [
      [for (var i = 0; i < 9; i++) lugar('$i'), lugar('a'), lugar('fav')],
    ];
    final plano = await planejar(const Favoritos(ids: {'fav'}, usar: true));
    expect(ids(plano), ['fav']);
    expect(plano.paradas.single.motivo, 'One of your favorites.');
    expect(plano.favoritos, SobreFavoritos.usados);
    expect(modelo.vistos!.single.map((c) => c.ponto.id), ['fav']);
  });

  test('usar: basta o favorito servir a uma das etapas', () async {
    busca.devolve = [
      [lugar('a')],
      [lugar('b'), lugar('fav', norte: -0.03)],
    ];
    final plano = await planejar(
      const Favoritos(ids: {'fav'}, usar: true),
      etapas: [etapa(15), etapa(20)],
    );
    expect(ids(plano), ['a', 'fav']);
  });

  test('usar sem nenhum que caiba diz o motivo e não troca', () async {
    const usar = Favoritos(ids: {'fav'}, usar: true);
    busca.devolve = [
      [lugar('a')],
    ];
    final longe = await planejar(usar);
    expect(longe.favoritos, SobreFavoritos.nenhum);
    expect(longe.paradas, isEmpty);
    expect(longe.texto, contains('distance'));

    busca.devolve = [
      [lugar('a'), lugar('fav', horario: aberto(9, 18))],
    ];
    final fechado = await planejar(usar);
    expect(fechado.favoritos, SobreFavoritos.nenhum);
    expect(fechado.texto, contains('closed'));

    // Aberto às 14h, mas só se chega depois de fechar
    busca.devolve = [
      [lugar('a'), lugar('fav', horario: aberto(9, 21), norte: 2)],
    ];
    final tarde = await planejar(usar, etapas: [etapa(14)]);
    expect(tarde.favoritos, SobreFavoritos.nenhum);
    expect(tarde.paradas, isEmpty);
  });

  test('não usar: nenhum favorito entra, nem perto da anterior', () async {
    busca
      ..devolve = [
        [lugar('fav'), lugar('a')],
        [lugar('fav'), lugar('b', norte: -0.04)],
      ]
      ..longe = [lugar('fav2'), lugar('c')];
    final plano = await planejar(
      const Favoritos(ids: {'fav', 'fav2'}, usar: false),
      etapas: [etapa(15), etapa(20)],
    );
    expect(ids(plano), ['a', 'c']);
    expect(plano.favoritos, SobreFavoritos.fora);
  });

  test('usar: larga a parada que atrasaria a chegada ao favorito', () async {
    busca.devolve = [
      [lugar('longe', norte: 0.5)],
      [lugar('fav', horario: aberto(9, 16))],
    ];
    final plano = await planejar(
      const Favoritos(ids: {'fav'}, usar: true),
      etapas: [etapa(14), etapa(15)],
    );
    expect(ids(plano), ['fav']);
  });

  test('no ajuste, a pessoa pode trocar o favorito por outro', () async {
    modelo.montagem = (
      texto: '',
      escolhas: [(etapa: 1, id: 'b', motivo: 'Outro, como pediu.')],
    );
    busca.devolve = [
      [lugar('a')],
      [lugar('fav'), lugar('b')],
    ];
    final plano = await planejar(
      const Favoritos(ids: {'fav'}, antes: true),
      etapas: [
        etapa(15, manter: 'a'),
        etapa(20),
      ],
      temRoteiro: true,
    );
    expect(modelo.vistos![1].map((c) => c.ponto.id), ['fav', 'b']);
    expect(ids(plano), ['a', 'b']);
    expect(plano.favoritos, isNull);
  });

  test('no ajuste vale a resposta do roteiro anterior', () async {
    busca.devolve = [
      [lugar('a')],
      [lugar('fav'), lugar('b')],
    ];
    Future<Plano> ajustar(bool? antes) => planejar(
      Favoritos(ids: const {'fav'}, antes: antes),
      etapas: [
        etapa(15, manter: 'a'),
        etapa(20),
      ],
      temRoteiro: true,
    );
    expect(ids(await ajustar(true)), ['a', 'fav']);
    expect(ids(await ajustar(false)), ['a', 'b']);
    expect((await ajustar(null)).paradas, hasLength(2));

    // Outro roteiro na mesma conversa pergunta de novo
    final novo = await planejar(
      const Favoritos(ids: {'fav'}, antes: false),
      etapas: [etapa(15), etapa(20)],
      temRoteiro: true,
    );
    expect(novo.favoritos, SobreFavoritos.perguntar);
  });
}
