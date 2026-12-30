import 'package:server/application/ganchos.dart';
import 'package:server/application/planejar.dart';
import 'package:server/core/result.dart';
import 'package:server/data/trajetos_estimados.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/domain/planejador.dart';
import 'package:test/test.dart';

import 'apoio_planejar.dart';

Etapa etapa(TipoEtapa tipo, int hora) =>
    Etapa(tipo: tipo, chegada: as(hora), minutos: 60);

void main() {
  test('com chuva, nada ao ar livre, a não ser que só haja isso', () {
    final etapas = [
      etapa(TipoEtapa.museu, 14),
      etapa(TipoEtapa.parque, 16),
      etapa(TipoEtapa.outro, 18),
    ];
    List<TipoEtapa> tipos(String m, [List<Etapa>? e]) => [
      for (final x in antesDeBuscar(e ?? etapas, m)) x.tipo,
    ];
    const ambos = [TipoEtapa.museu, TipoEtapa.parque];
    expect(tipos('amanhã vai chover'), [TipoEtapa.museu]);
    expect(tipos('não vai chover'), ambos);
    expect(tipos('passeio'), ambos);
    expect(tipos('parque na chuva', [etapas[1]]), [TipoEtapa.parque]);
  });

  test('sauna, swing e strip só entram para quem falou deles', () {
    final etapas = [etapa(TipoEtapa.teatro, 18), etapa(TipoEtapa.sauna, 21)];
    List<TipoEtapa> tipos(String m, [List<String> ditos = const []]) => [
      for (final e in antesDeBuscar(etapas, m, ditos: ditos)) e.tipo,
    ];
    expect(tipos('algo diferente', ['gosta de cinema']), [TipoEtapa.teatro]);
    expect(tipos('teatro e sauna'), hasLength(2));
    expect(tipos('algo diferente', ['gosta de sauna']), hasLength(2));
    // Sozinha, é o próprio pedido com outras palavras
    expect(antesDeBuscar([etapas.last], 'relaxar no vapor'), hasLength(1));
  });

  test(
    'come perto da parada anterior, e o texto não cita outro lugar',
    () async {
      final modelo = ModeloFalso()
        ..entendido = Entendido(
          acao: Acao.roteiro,
          etapas: [
            etapa(TipoEtapa.diversoes, 15),
            etapa(TipoEtapa.restaurante, 18),
          ],
        )
        ..montagem = (
          texto: 'Diversão e jantar no Bistrô do Hotel.',
          escolhas: [
            (etapa: 0, id: 'Parque', motivo: 'O Bistrô do Hotel é ótimo.'),
            (etapa: 1, id: 'Bistrô do Hotel', motivo: 'Francês.'),
          ],
        );
      final busca = BuscaFalsa()
        ..devolve = [
          [lugar('Parque', norte: 0.1)],
          [lugar('Bistrô do Hotel', norte: 0.001)],
        ]
        ..longe = [lugar('Cantina ao lado', norte: 0.101)];
      final r =
          await Planejar(
            planejador: modelo,
            busca: busca,
            trajetos: {
              for (final t in Transporte.values) t: TrajetosEstimados(t),
            },
          )(
            PedidoDePlano(
              mensagem: 'parque e jantar',
              centro: casa,
              momento: Momento(agora, -180),
              transporte: Transporte.carro,
            ),
          );
      final plano = (r as Ok<Plano?>).valor!;
      expect(plano.paradas.map((p) => p.ponto.nome), [
        'Parque',
        'Cantina ao lado',
      ]);
      expect(plano.paradas.first.motivo, 'An option for this time.');
      expect(plano.paradas.last.motivo, 'It is close to the previous stop.');
      expect(plano.texto, 'Here is your itinerary.');
    },
  );

  test('sem nada que combine, ainda come perto, e com aviso', () async {
    final modelo = ModeloFalso()
      ..entendido = Entendido(
        acao: Acao.roteiro,
        etapas: [
          etapa(TipoEtapa.turismo, 15),
          Etapa(
            tipo: TipoEtapa.restaurante,
            chegada: as(18),
            minutos: 60,
            palavras: const ['brunch'],
          ),
        ],
      );
    final busca = BuscaFalsa()
      ..devolve = [
        [lugar('Mirante', norte: 0.1)],
        [lugar('Do hotel', norte: 0.001, combina: false)],
      ]
      ..longe = [lugar('Ao lado', norte: 0.101, combina: false)];
    final r =
        await Planejar(
          planejador: modelo,
          busca: busca,
          trajetos: {
            for (final t in Transporte.values) t: TrajetosEstimados(t),
          },
        )(
          PedidoDePlano(
            mensagem: 'mirante e brunch',
            centro: casa,
            momento: Momento(agora, -180),
            transporte: Transporte.carro,
          ),
        );
    final ultima = (r as Ok<Plano?>).valor!.paradas.last;
    expect(ultima.ponto.nome, 'Ao lado');
    expect(ultima.motivo, startsWith('Not exactly'));
  });
}
