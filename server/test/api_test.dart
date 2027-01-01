import 'dart:convert';
import 'dart:io';

import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

class RelogioFalso implements Relogio {
  RelogioFalso(this.hora);
  DateTime hora;
  @override
  DateTime agora() => hora;
}

class Conexao implements HttpConnectionInfo {
  Conexao(String ip) : remoteAddress = InternetAddress(ip);
  @override
  final InternetAddress remoteAddress;
  @override
  int get remotePort => 50000;
  @override
  int get localPort => 8080;
}

class FonteQuebrada implements FontePontos {
  @override
  bool get demonstracao => false;
  @override
  List<String> get atribuicoes => const [];
  @override
  Future<Result<List<Ponto>>> buscar(Area area) =>
      throw StateError('falhou em -23.5614,-46.6559');
}

class FonteForaDoAr implements FontePontos {
  @override
  bool get demonstracao => false;
  @override
  List<String> get atribuicoes => const [];
  @override
  Future<Result<List<Ponto>>> buscar(Area area) async =>
      const Erro(FonteIndisponivel('fonte fora do ar'));
}

const paulista = 'lat=-23.5614&lng=-46.6559';

void main() {
  late RelogioFalso relogio;
  late List<String> log;

  Handler api({String? cabecalhoIp, FontePontos? fonte, int limite = 60}) {
    final buscar = BuscarPontos(
      fonte: fonte ?? FonteDemonstracao(relogio),
      relogio: relogio,
    );
    return criarApi(
      buscarPontos: buscar,
      acompanharPontos: AcompanharPontos(buscar),
      perguntar: Perguntar(buscarPontos: buscar, assistente: null),
      relogio: relogio,
      registrar: log.add,
      pedidosPorMinuto: limite,
      cabecalhoIp: cabecalhoIp,
    );
  }

  Future<(Response, Map<String, dynamic>)> pedir(
    Handler h,
    String caminho, {
    String ip = '203.0.113.1',
    Map<String, String>? cabecalhos,
  }) async {
    final r = await h(
      Request(
        'GET',
        Uri.parse('http://teste$caminho'),
        headers: cabecalhos,
        context: {'shelf.io.connection_info': Conexao(ip)},
      ),
    );
    return (r, jsonDecode(await r.readAsString()) as Map<String, dynamic>);
  }

  List<Map<String, dynamic>> pontosDe(Map<String, dynamic> corpo) =>
      (corpo['pontos'] as List).cast<Map<String, dynamic>>();

  setUp(() {
    relogio = RelogioFalso(DateTime.utc(2026, 12, 27, 23, 30));
    log = [];
  });

  test('GET /health responde ok', () async {
    final (r, corpo) = await pedir(api(), '/health');
    expect(r.statusCode, 200);
    expect(corpo, {'status': 'ok'});
  });

  test('devolve os lugares da área, do mais perto ao mais longe', () async {
    final (r, corpo) = await pedir(api(), '/v1/pontos?$paulista&raio=2000');

    expect(r.statusCode, 200);
    expect(r.headers['content-type'], contains('application/json'));
    expect(corpo['demonstracao'], isTrue);
    expect(corpo['atualizadoEm'], '2026-12-27T23:30:00.000Z');
    expect(pontosDe(corpo).map((p) => p['nome']), [
      'Bar do Pátio',
      'Cine Aurora',
      'Casa Manjericão',
      'Mirante da Vila',
      'Subsolo',
    ]);
    final bar = pontosDe(corpo).first;
    expect(bar['categoria'], 'bar');
    expect((bar['horario'] as Map)['fusoMinutos'], -180);
    expect(((bar['horario'] as Map)['periodos'] as List).first, {
      'dia': 1,
      'abre': '17:00',
      'fecha': '00:00',
    });
    expect((bar['programacao'] as List).single, {
      'titulo': 'Jazz no pátio',
      'descricao': isNotEmpty,
      'inicio': '2026-12-27T23:00:00.000Z',
      'fim': '2026-12-28T01:00:00.000Z',
    });
  });

  test('programação que passa da meia-noite continua valendo', () async {
    // 2h da manhã em São Paulo
    relogio.hora = DateTime.utc(2026, 12, 28, 5);
    final (_, corpo) = await pedir(
      api(),
      '/v1/pontos?$paulista&categorias=balada',
    );
    final evento =
        (pontosDe(corpo).single['programacao'] as List).single as Map;
    expect(evento['inicio'], '2026-12-28T02:00:00.000Z');
    expect(evento['fim'], '2026-12-28T08:00:00.000Z');
  });

  test('alemDe deixa de fora os de perto', () async {
    Future<Set<Object?>> ids(String q) async {
      final (_, corpo) = await pedir(api(), '/v1/pontos?$paulista&$q');
      return {for (final p in corpo['pontos'] as List) (p as Map)['id']};
    }

    final todos = await ids('raio=5000');
    final perto = await ids('raio=800');
    expect(perto, isNotEmpty);
    expect(await ids('raio=5000&alemDe=800'), todos.difference(perto));
  });

  test('raio e categorias filtram', () async {
    final (_, perto) = await pedir(api(), '/v1/pontos?$paulista&raio=300');
    expect(pontosDe(perto).map((p) => p['nome']), ['Bar do Pátio']);

    final (_, dois) = await pedir(
      api(),
      '/v1/pontos?$paulista&categorias=cinema,balada',
    );
    expect(pontosDe(dois).map((p) => p['categoria']), ['cinema', 'balada']);
  });

  test('longe de qualquer exemplo a lista vem vazia', () async {
    final (r, corpo) = await pedir(api(), '/v1/pontos?lat=0&lng=0');
    expect(r.statusCode, 200);
    expect(corpo['pontos'], isEmpty);
  });

  for (final (consulta, campo) in [
    ('', 'lat'),
    ('lat=abc&lng=0', 'lat'),
    ('lat=91&lng=0', 'lat'),
    ('lat=NaN&lng=0', 'lat'),
    ('lat=0', 'lng'),
    ('lat=0&lng=-181', 'lng'),
    ('lat=0&lng=0&raio=99', 'raio'),
    ('lat=0&lng=0&raio=20001', 'raio'),
    ('lat=0&lng=0&raio=1.5', 'raio'),
    ('lat=0&lng=0&alemDe=3000', 'alemDe'),
    ('lat=0&lng=0&alemDe=-1', 'alemDe'),
    ('lat=0&lng=0&categorias=bar,praia', 'categorias'),
  ]) {
    test('400 em "$consulta" explica o campo $campo', () async {
      final (r, corpo) = await pedir(api(), '/v1/pontos?$consulta');
      expect(r.statusCode, 400);
      expect(corpo['erro'], startsWith(campo));
    });
  }

  test('503 quando a fonte está fora do ar, e não uma lista vazia', () async {
    final (r, corpo) = await pedir(
      api(fonte: FonteForaDoAr()),
      '/v1/pontos?$paulista',
    );
    expect(r.statusCode, 503);
    expect(corpo['erro'], 'fonte fora do ar');
  });

  test('429 acima do limite, liberado na janela seguinte', () async {
    final h = api(limite: 2);
    for (var i = 0; i < 2; i++) {
      expect((await pedir(h, '/v1/pontos?$paulista')).$1.statusCode, 200);
    }
    relogio.hora = relogio.hora.add(const Duration(seconds: 20));
    final (r, corpo) = await pedir(h, '/v1/pontos?$paulista');
    expect(r.statusCode, 429);
    expect(r.headers['retry-after'], '40');
    expect(corpo['erro'], isNotEmpty);
    expect((await pedir(h, '/health')).$1.statusCode, 200);

    relogio.hora = relogio.hora.add(const Duration(seconds: 40));
    expect((await pedir(h, '/v1/pontos?$paulista')).$1.statusCode, 200);
  });

  test('o limite é por IP: um cliente não bloqueia os outros', () async {
    final h = api(limite: 1);
    Future<int> status(String ip) async =>
        (await pedir(h, '/v1/pontos?$paulista', ip: ip)).$1.statusCode;

    expect(await status('203.0.113.1'), 200);
    expect(await status('203.0.113.1'), 429);
    expect(await status('203.0.113.2'), 200);
  });

  test('atrás de um intermediário, vale o IP que ele informa', () async {
    Future<int> status(Handler h, String informado) async => (await pedir(
      h,
      '/v1/pontos?$paulista',
      cabecalhos: {'cf-connecting-ip': informado},
    )).$1.statusCode;

    final h = api(limite: 1, cabecalhoIp: 'CF-Connecting-IP');
    expect(await status(h, '198.51.100.1'), 200);
    expect(await status(h, '198.51.100.1'), 429);
    expect(await status(h, '198.51.100.2'), 200);
    // O que não é um IP não abre uma contagem nova
    expect(await status(h, 'x'), 200);
    expect(await status(h, 'y'), 429);

    // Sem intermediário, qualquer um escreveria o cabeçalho
    final direto = api(limite: 1);
    expect(await status(direto, '198.51.100.1'), 200);
    expect(await status(direto, '198.51.100.2'), 429);
  });

  test('coordenadas não aparecem no log, nem quando há erro', () async {
    await pedir(api(), '/v1/pontos?$paulista');
    await pedir(api(), '/v1/pontos?lat=-23.5614&lng=x');
    final (r, corpo) = await pedir(
      api(fonte: FonteQuebrada()),
      '/v1/pontos?$paulista',
    );

    expect(r.statusCode, 500);
    expect(corpo, {'erro': 'erro interno'});
    await pedir(api(), '/v1/pontos/-23.5614,-46.6559');
    final cheio = api(limite: 0);
    await pedir(cheio, '/v1/pontos/-23.5614,-46.6559');
    expect(log, hasLength(5));
    expect(log.join('\n'), isNot(anyOf(contains('23.56'), contains('46.65'))));
  });

  test('endereço desconhecido devolve 404 em JSON', () async {
    for (final caminho in ['/nada', '/v1/nada']) {
      final (r, corpo) = await pedir(api(), caminho);
      expect(r.statusCode, 404);
      expect(corpo['erro'], isNotEmpty);
    }
  });
}
