import 'package:server/application/planejar.dart';
import 'package:server/core/idioma.dart';
import 'package:server/core/result.dart';
import 'package:server/data/trajetos_estimados.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/domain/planejador.dart';
import 'package:test/test.dart';

import 'apoio_planejar.dart';

void main() {
  late ModeloFalso modelo;
  setUp(() => modelo = ModeloFalso());

  Future<Plano> planejar(
    String mensagem, {
    List<FalaAnterior> conversa = const [],
    Favoritos favoritos = const Favoritos(),
  }) async {
    final r =
        await Planejar(
          planejador: modelo,
          busca: BuscaFalsa()
            ..devolve = [
              [lugar('a'), lugar('fav')],
            ],
          trajetos: {
            for (final t in Transporte.values) t: TrajetosEstimados(t),
          },
        )(
          PedidoDePlano(
            mensagem: mensagem,
            centro: casa,
            momento: Momento(agora, -180),
            conversa: conversa,
            favoritos: favoritos,
          ),
        );
    return (r as Ok<Plano?>).valor!;
  }

  const pedido = 'Hoje quero fazer algo diferente';
  final entendido = Entendido(
    acao: Acao.roteiro,
    etapas: [Etapa(tipo: TipoEtapa.restaurante, chegada: as(20), minutos: 90)],
  );

  for (final idioma in Idioma.values) {
    test('${idioma.name}: cada opção de transporte retoma o pedido', () async {
      await comIdioma(idioma, () async {
        modelo.entendido = entendido;
        final pergunta = await planejar(pedido);
        expect(pergunta.acao, Acao.pergunta);
        expect(pergunta.opcoes, hasLength(Transporte.values.length));
        for (final (i, opcao) in pergunta.opcoes.indexed) {
          final plano = await planejar(
            opcao,
            conversa: [
              (daPessoa: true, texto: 'oi'),
              (daPessoa: true, texto: pedido),
              (daPessoa: false, texto: pergunta.texto),
            ],
          );
          expect(modelo.lido!.mensagem, pedido);
          expect(modelo.lido!.conversa.single.texto, 'oi');
          expect(plano.acao, Acao.roteiro);
          expect(plano.paradas.single.ponto.id, 'a');
          expect(plano.paradas.single.trajeto.modo, Transporte.values[i]);
          expect(
            plano.transporte,
            Transporte.values[i],
            reason: 'o app guarda o que a pessoa respondeu',
          );
        }
      });
    });
  }

  test('a resposta escrita à mão também retoma', () async {
    for (final (texto, transporte) in const [
      ('transporte publico', Transporte.publico),
      ('De ônibus.', Transporte.publico),
      ('metrô', Transporte.publico),
      ('vou de carro', Transporte.carro),
      ('Uber', Transporte.carro),
      ('a pé!', Transporte.aPe),
      ('Transporte público, por favor', Transporte.publico),
      ('ônibus e metrô', Transporte.publico),
      ('carro mesmo', Transporte.carro),
      ('no carro', Transporte.carro),
      ("I'll walk", Transporte.aPe),
    ]) {
      modelo.entendido = entendido;
      final plano = await planejar(
        texto,
        conversa: [
          (daPessoa: true, texto: pedido),
          (daPessoa: false, texto: 'Como você prefere se deslocar?'),
        ],
      );
      expect(modelo.lido!.mensagem, pedido, reason: texto);
      expect(plano.transporte, transporte, reason: texto);
    }
  });

  const esperando = <FalaAnterior>[
    (daPessoa: true, texto: pedido),
    (daPessoa: false, texto: 'Como você prefere se deslocar?'),
  ];

  test('sem um transporte só, o modelo decide', () async {
    modelo.entendido = entendido;
    for (final texto in [
      'não tenho carro',
      'carro ou a pé',
      'tanto faz',
      'museu do transporte público',
      'não, por favor',
    ]) {
      await planejar(texto, conversa: esperando);
      expect(modelo.lido!.mensagem, texto);
    }
  });

  test('responder de novo depois de uma falha também retoma', () async {
    modelo.entendido = entendido;
    await planejar(
      'Transporte público',
      conversa: [...esperando, (daPessoa: true, texto: 'Carro')],
    );
    expect(modelo.lido!.mensagem, pedido);
    expect(modelo.lido!.conversa, isEmpty);
    expect(modelo.lido!.transporte, Transporte.publico);
  });

  test('a pergunta dos favoritos vem depois e não perde o pedido', () async {
    modelo.entendido = entendido;
    Future<Plano> responder(bool? usar) => planejar(
      'Transporte público',
      conversa: esperando,
      favoritos: Favoritos(ids: {'fav'}, usar: usar),
    );
    expect((await responder(null)).favoritos, SobreFavoritos.perguntar);
    final com = await responder(true);
    expect(com.paradas.single.ponto.id, 'fav');
    expect(com.transporte, Transporte.publico);
    expect((await responder(false)).paradas.single.ponto.id, 'a');
    expect(modelo.lido!.mensagem, pedido);
  });

  test('o roteiro sem frase do modelo ganha uma', () async {
    modelo
      ..entendido = entendido
      ..montagem = (texto: '', escolhas: []);
    final plano = await planejar('Carro', conversa: esperando);
    expect(plano.paradas, isNotEmpty);
    expect(plano.texto, 'Here is your itinerary.');
  });

  test('outro assunto, ou sem a pergunta antes, segue como veio', () async {
    modelo.entendido = const Entendido(acao: Acao.conversa, texto: 'Certo.');
    await planejar(
      'esquece, quero um museu',
      conversa: [
        (daPessoa: true, texto: pedido),
        (daPessoa: false, texto: 'Como você prefere se deslocar?'),
      ],
    );
    expect(modelo.lido!.mensagem, 'esquece, quero um museu');
    expect(modelo.lido!.conversa, hasLength(2));
    await planejar(
      'Carro',
      conversa: [
        (daPessoa: true, texto: pedido),
        (daPessoa: false, texto: 'Do que você gosta?'),
      ],
    );
    expect(modelo.lido!.mensagem, 'Carro');
  });

  test('o modelo sem nada a dizer não deixa a pessoa sem resposta', () async {
    for (final acao in Acao.values) {
      modelo.entendido = Entendido(acao: acao);
      expect((await planejar('hm')).texto, isNotEmpty, reason: acao.name);
    }
  });
}
