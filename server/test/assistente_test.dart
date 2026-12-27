import 'dart:convert';
import 'dart:io';

import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/domain/assistente.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

class RelogioParado implements Relogio {
  @override
  DateTime agora() => DateTime.utc(2026, 12, 27, 23, 30);
}

class AssistenteFalso implements Assistente {
  Pergunta? recebida;
  Result<Resposta> devolve = const Ok(Resposta(texto: 'ok'));
  @override
  Future<Result<Resposta>> responder(Pergunta pergunta) async {
    recebida = pergunta;
    return devolve;
  }
}

/// Os blocos JSON de `docs/API.md`: o contrato que o app também segue.
List<Map<String, Object?>> exemplos() => [
  for (final m in RegExp(
    r'```json\s*(\{.*?\})\s*```',
    dotAll: true,
  ).allMatches(File('../docs/API.md').readAsStringSync()))
    jsonDecode(m[1]!) as Map<String, Object?>,
];

void main() {
  late AssistenteFalso assistente;
  late List<String> log;
  final pedidoCerto = exemplos()[2];

  Future<(int, Map<String, Object?>)> pedir(
    Object? corpo, {
    bool comChave = true,
    Handler? api,
  }) async {
    final buscar = BuscarPontos(
      fonte: FonteDemonstracao(RelogioParado()),
      relogio: RelogioParado(),
    );
    final handler =
        api ??
        criarApi(
          buscarPontos: buscar,
          acompanharPontos: AcompanharPontos(buscar),
          perguntar: Perguntar(
            buscarPontos: buscar,
            assistente: comChave ? assistente : null,
          ),
          relogio: RelogioParado(),
          registrar: log.add,
        );
    final r = await handler(
      Request(
        'POST',
        Uri.parse('http://teste/v1/assistente'),
        body: corpo is String ? corpo : jsonEncode(corpo),
      ),
    );
    return (
      r.statusCode,
      jsonDecode(await r.readAsString()) as Map<String, Object?>,
    );
  }

  setUp(() {
    assistente = AssistenteFalso();
    log = [];
  });

  test('segue o exemplo da documentação', () async {
    final exemplo = exemplos()[3];
    final sugestao = (exemplo['sugestoes']! as List).single as Map;
    assistente.devolve = Ok(
      Resposta(
        texto: exemplo['texto']! as String,
        sugestoes: [
          (id: sugestao['id'] as String, motivo: sugestao['motivo'] as String),
        ],
      ),
    );
    final (status, corpo) = await pedir(pedidoCerto);
    expect(status, 200);
    expect(corpo, exemplo);
  });

  test('o assistente recebe só lugares pedidos que o servidor tem', () async {
    await pedir({
      ...pedidoCerto,
      'ids': ['demo-cine-aurora', 'demo-bar-do-patio', 'inventado'],
    });
    final p = assistente.recebida!;
    expect(p.lugares.map((l) => l.ponto.id), [
      'demo-bar-do-patio',
      'demo-cine-aurora',
    ]);
    expect(p.lugares.first.metros, inInclusiveRange(100, 200));
    expect(p.momento.instante, DateTime.utc(2026, 12, 27, 23, 30));
    expect(p.momento.fusoMinutos, -180);
  });

  test('descarta sugestão desconhecida, repetida ou fora do pedido', () async {
    assistente.devolve = const Ok(
      Resposta(
        texto: 'Veja.',
        sugestoes: [
          (id: 'inventado', motivo: 'a'),
          (id: 'demo-subsolo', motivo: 'existe, mas não foi pedido'),
          (id: 'demo-bar-do-patio', motivo: 'b'),
          (id: 'demo-bar-do-patio', motivo: 'c'),
        ],
      ),
    );
    final (_, corpo) = await pedir({
      ...pedidoCerto,
      'ids': ['demo-bar-do-patio'],
    });
    expect(corpo['sugestoes'], [
      {'id': 'demo-bar-do-patio', 'motivo': 'b'},
    ]);
  });

  test('sem lugares, responde sem gastar uma chamada', () async {
    final (status, corpo) = await pedir({...pedidoCerto, 'ids': <String>[]});
    expect(status, 200);
    expect(corpo['sugestoes'], isEmpty);
    expect(assistente.recebida, isNull);
  });

  test('sem chave, diz que está no modo básico', () async {
    final (status, corpo) = await pedir(pedidoCerto, comChave: false);
    expect(status, 200);
    expect(corpo, {'modo': 'basico'});
  });

  test('assistente fora do ar vira 503 com mensagem', () async {
    assistente.devolve = const Erro(AssistenteIndisponivel('não deu'));
    final (status, corpo) = await pedir(pedidoCerto);
    expect(status, 503);
    expect(corpo, {'erro': 'não deu'});
  });

  for (final (nome, corpo, motivo) in [
    ('texto solto', 'oi', 'JSON'),
    ('lista', '[]', 'objeto'),
    ('mensagem vazia', {...pedidoCerto, 'mensagem': ' '}, 'mensagem'),
    ('mensagem longa', {...pedidoCerto, 'mensagem': 'a' * 501}, 'mensagem'),
    ('lat impossível', {...pedidoCerto, 'lat': 91}, 'lat'),
    ('lng em texto', {...pedidoCerto, 'lng': '1'}, 'lng'),
    ('hora sem fuso', {...pedidoCerto, 'hora': '2026-12-27T20:30'}, 'hora'),
    (
      'ids que não são textos',
      {
        ...pedidoCerto,
        'ids': [1],
      },
      'ids',
    ),
    (
      'ids demais',
      {...pedidoCerto, 'ids': List.generate(101, (i) => '$i')},
      'ids',
    ),
    ('corpo enorme', 'x' * 40000, 'grande'),
  ]) {
    test('recusa $nome com 400', () async {
      final (status, resposta) = await pedir(corpo);
      expect(status, 400);
      expect(resposta['erro'], contains(motivo));
      expect(assistente.recebida, isNull);
    });
  }

  test('o log não guarda mensagem, local nem lugares', () async {
    await pedir(pedidoCerto);
    expect(log.single, matches(r'^POST /v1/assistente 200 \d+ms$'));
  });

  test('perguntas têm limite próprio por minuto', () async {
    final buscar = BuscarPontos(
      fonte: FonteDemonstracao(RelogioParado()),
      relogio: RelogioParado(),
    );
    final api = criarApi(
      buscarPontos: buscar,
      acompanharPontos: AcompanharPontos(buscar),
      perguntar: Perguntar(buscarPontos: buscar, assistente: assistente),
      relogio: RelogioParado(),
      registrar: log.add,
      perguntasPorMinuto: 2,
    );
    final status = [
      for (var i = 0; i < 3; i++) (await pedir(pedidoCerto, api: api)).$1,
    ];
    expect(status, [200, 200, 429]);
  });
}
