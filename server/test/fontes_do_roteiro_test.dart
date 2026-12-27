import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/result.dart';
import 'package:server/data/busca_openstreetmap.dart';
import 'package:server/data/planejador_groq.dart';
import 'package:server/data/trajetos_tomtom.dart';
import 'package:server/data/trajetos_transitous.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/planejador.dart';
import 'package:test/test.dart';

const chave = 'chave-secreta-de-teste';
const casa = Coordenada(-23.56141234, -46.65591234);
const longe = Coordenada(-23.5874, -46.6576);
final hora = DateTime.utc(2026, 12, 28, 18);

http.Response json(Object corpo, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(corpo)), status);

void main() {
  late List<String> log;
  late List<http.Request> pedidos;
  setUp(() {
    log = [];
    pedidos = [];
  });
  http.Client cliente(http.Response Function() resposta) =>
      MockClient((p) async {
        pedidos.add(p);
        return resposta();
      });

  group('Groq', () {
    PlanejadorGroq groq(http.Response Function() resposta) => PlanejadorGroq(
      cliente: cliente(resposta),
      chave: chave,
      modelo: 'modelo',
      skills: (entender: 'ENTENDER', ajustar: 'AJUSTAR', montar: 'MONTAR'),
      registrar: log.add,
    );
    http.Response escolha(Object conteudo, {String fim = 'stop'}) => json({
      'choices': [
        {
          'finish_reason': fim,
          'message': {'content': jsonEncode(conteudo)},
        },
      ],
    });
    final entendido = {
      'acao': 'roteiro',
      'texto': '',
      'opcoes': <String>[],
      'dia': '2026-12-27',
      'etapas': [
        {
          'tipo': 'restaurante',
          'palavras': ['sushi'],
          'lgbt': false,
          'chegada': '20:00',
          'minutos': 90,
          'manter': '',
        },
        {
          'tipo': 'balada',
          'palavras': <String>[],
          'lgbt': true,
          'chegada': '00:30',
          'minutos': 999,
          'manter': 'Aloka',
        },
      ],
      'aprendido': [
        {'texto': 'gosta de sushi', 'sensivel': false},
      ],
      'transporte': 'a_pe',
    };
    PedidoDePlano pedido({bool temRoteiro = false}) => PedidoDePlano(
      mensagem: 'troca o jantar',
      centro: casa,
      momento: Momento(DateTime.utc(2026, 12, 27, 16), -180),
      gostos: const ['curte samba'],
      temRoteiro: temRoteiro,
    );

    test('lê as etapas na hora da pessoa e vira o dia', () async {
      final r = await groq(() => escolha(entendido)).entender(pedido());
      final lido = (r as Ok<Entendido?>).valor!;
      expect(lido.etapas.map((e) => e.chegada), [
        DateTime.utc(2026, 12, 27, 23),
        DateTime.utc(2026, 12, 28, 3, 30),
      ]);
      expect(lido.etapas.last.minutos, 300);
      expect(lido.etapas.map((e) => e.manter), [null, 'Aloka']);
      expect(lido.transporte, Transporte.aPe);
      expect(lido.aprendidos.single.texto, 'gosta de sushi');
    });

    test('manda os gostos, mas não a posição; ajusta só com roteiro', () async {
      final modelo = groq(() => escolha(entendido));
      await modelo.entender(pedido());
      expect(pedidos.single.headers['authorization'], 'Bearer $chave');
      expect(pedidos.single.body, contains('curte samba'));
      expect(pedidos.single.body, isNot(contains('23.56')));
      expect(pedidos.single.body, isNot(contains('AJUSTAR')));
      await modelo.entender(pedido(temRoteiro: true));
      expect(pedidos.last.body, contains('AJUSTAR'));
    });

    test('resposta fora do formato ganha uma segunda chance', () async {
      final ruim = json({
        'error': {
          'code': 'json_validate_failed',
          'message': 'Falhou',
          'failed_generation': 'troca o jantar',
        },
      }, 400);
      final respostas = [
        ruim,
        escolha({...entendido, 'transporte': 'nao_disse'}),
      ];
      final r = await groq(() => respostas.removeAt(0)).entender(pedido());
      expect((r as Ok<Entendido?>).valor!.transporte, isNull);
      expect(pedidos, hasLength(2));

      expect(await groq(() => ruim).entender(pedido()), isA<Erro<Object?>>());
      expect(pedidos, hasLength(4));
      expect(log.last, 'Groq: status 400 json_validate_failed');
      expect(log.join(), isNot(contains('jantar')));
    });

    test('defeito no nosso formato diz qual; o resto não vai ao log', () async {
      for (final (mensagem, esperado) in [
        ('invalid JSON schema for x', 'invalid JSON schema for x'),
        ('você disse: troca o jantar', 'invalid_request_error'),
      ]) {
        final erro = {'type': 'invalid_request_error', 'message': mensagem};
        await groq(() => json({'error': erro}, 400)).entender(pedido());
        expect(log.last, 'Groq: status 400 $esperado');
      }
    });

    test('cota esgotada não é falha; o resto é, sem vazar nada', () async {
      final cota = await groq(() => json({}, 429)).entender(pedido());
      expect((cota as Ok<Entendido?>).valor, isNull);
      for (final ruim in [
        json({'error': chave}, 401),
        escolha(entendido, fim: 'length'),
        escolha({'acao': 'outra'}),
        http.Response('<html>', 200),
      ]) {
        expect(await groq(() => ruim).entender(pedido()), isA<Erro<Object?>>());
      }
      expect(log, hasLength(5));
      expect(log.join(), isNot(contains(chave)));
      expect(log.join(), isNot(contains('jantar')));
    });
  });

  group('busca', () {
    final etapa = Etapa(
      tipo: TipoEtapa.restaurante,
      chegada: hora,
      minutos: 60,
      palavras: const ['Japonês', 'sushi"];out;', 'x'],
    );
    Map<String, Object?> lugar(int id, Map<String, String> marcas) => {
      'type': 'node',
      'id': id,
      'lat': -23.56 - id / 1000,
      'lon': -46.65,
      'tags': {'amenity': 'restaurant', ...marcas},
    };

    test('as palavras do modelo não mudam a consulta', () {
      final consulta = consultaDasEtapas(casa, [etapa]);
      expect(consulta, contains('j(a|á|â|ã)p'));
      expect(consulta, isNot(contains('"];out;')));
      expect('out '.allMatches(consulta), hasLength(1));
    });

    test('procura pelo nome o lugar que continua no roteiro', () {
      final consulta = consultaDasEtapas(casa, [
        Etapa(
          tipo: TipoEtapa.bar,
          chegada: hora,
          minutos: 60,
          manter: "Bar d'Hotel",
        ),
      ]);
      final nome = RegExp(
        RegExp(r'\["name"~"(.+?)",i\]').firstMatch(consulta)![1]!,
        caseSensitive: false,
      );
      expect(nome.hasMatch("Bar d'Hotel"), isTrue);
      expect(nome.hasMatch('Outro bar'), isFalse);
    });

    test('quem combina vem antes, mesmo mais longe', () async {
      final r = await BuscaOpenStreetMap(
        pausar: (_) async {},
        cliente: cliente(
          () => json({
            'elements': [
              lugar(1, {'name': 'Cantina'}),
              lugar(9, {'name': 'Nakombi', 'cuisine': 'sushi;japanese'}),
              lugar(2, {'name': 'Bar', 'amenity': 'bar'}),
              lugar(3, {}),
            ],
          }),
        ),
        registrar: log.add,
      ).buscar(casa, [etapa]);
      // A palavra perigosa vira "sushi out" e não acha nada
      final achados = (r as Ok<List<List<Candidato>>>).valor.single;
      expect(achados.map((c) => c.ponto.nome), ['Cantina', 'Nakombi']);

      final r2 =
          await BuscaOpenStreetMap(
            pausar: (_) async {},
            cliente: cliente(
              () => json({
                'elements': [
                  lugar(1, {'name': 'Cantina', 'lgbtq': 'welcome'}),
                  lugar(9, {'name': 'Nakombi', 'cuisine': 'sushi;japanese'}),
                ],
              }),
            ),
            registrar: log.add,
          ).buscar(casa, [
            Etapa(
              tipo: TipoEtapa.restaurante,
              chegada: hora,
              minutos: 60,
              palavras: const ['sushi'],
            ),
            Etapa(
              tipo: TipoEtapa.restaurante,
              chegada: hora,
              minutos: 60,
              lgbt: true,
            ),
          ]);
      final [sushi, lgbt] = (r2 as Ok<List<List<Candidato>>>).valor;
      expect(sushi.first.ponto.nome, 'Nakombi');
      expect(sushi.map((c) => c.combina), [true, false]);
      expect(lgbt.first.detalhe, 'LGBT');
    });
  });

  group('trajetos', () {
    Map<String, Object?> opcao(String saida, String chegada) => {
      'startTime': '2026-12-28T${saida}Z',
      'endTime': '2026-12-28T${chegada}Z',
      'legs': [
        {'mode': 'WALK'},
        {'mode': 'BUS', 'routeShortName': '6358-10'},
        {'mode': 'SUBWAY', 'routeShortName': 'METRÔ L2'},
      ],
    };

    test('transporte público: o que sai mais tarde e chega a tempo', () async {
      final fonte = TrajetosTransitous(
        cliente: cliente(
          () => json({
            'itineraries': [
              opcao('17:02:00', '17:51:00'),
              opcao('17:10:00', '17:58:00'),
              opcao('17:20:00', '18:05:00'),
            ],
          }),
        ),
        registrar: log.add,
      );
      final t = (await fonte.entre(casa, longe, hora, saindo: false))!;
      expect(t.saida, DateTime.utc(2026, 12, 28, 17, 10));
      expect(t.linhas, ['Bus 6358-10', 'METRÔ L2']);
      final q = pedidos.single.url.queryParameters;
      expect(q['arriveBy'], 'true');
      expect(q['fromPlace'], '-23.561,-46.656', reason: 'só aproximada');
    });

    test('carro: trânsito do TomTom; se falhar, estima e não vaza', () async {
      final certo = TrajetosTomTom(
        cliente: cliente(
          () => json({
            'routes': [
              {
                'summary': {
                  'departureTime': '2026-12-28T14:30:00-03:00',
                  'arrivalTime': '2026-12-28T15:00:00-03:00',
                },
              },
            ],
          }),
        ),
        chave: chave,
        registrar: log.add,
      );
      final t = (await certo.entre(casa, longe, hora, saindo: false))!;
      expect(t.chegada.difference(t.saida).inMinutes, 30);
      expect(t.estimado, isFalse);

      final fora = TrajetosTomTom(
        cliente: cliente(() => json({}, 403)),
        chave: chave,
        registrar: log.add,
      );
      final e = (await fora.entre(casa, longe, hora, saindo: false))!;
      expect(e.estimado, isTrue);
      expect(log, ['TomTom: status 403']);
    });
  });

  test('nenhuma chave da Groq nos arquivos do projeto', () {
    final padrao = RegExp(
      'gsk'
      '_[A-Za-z0-9]{20,}',
    );
    final arquivos = [
      for (final pasta in ['bin', 'lib', 'test', 'skills', '../docs'])
        ...Directory(pasta).listSync(recursive: true).whereType<File>(),
      for (final pasta in ['lib', 'test'])
        ...Directory('../apps/mobile/$pasta')
            .listSync(recursive: true)
            .whereType<File>(),
      File('../.env.example'),
      File('../README.md'),
    ];
    expect(arquivos.length, greaterThan(100));
    for (final a in arquivos) {
      final texto = latin1.decode(a.readAsBytesSync());
      expect(padrao.hasMatch(texto), isFalse, reason: a.path);
    }
  });
}
