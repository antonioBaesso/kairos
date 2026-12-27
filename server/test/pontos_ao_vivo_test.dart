import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:server/http/api.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';

/// Hora que anda junto com o tempo falso do teste.
final class RelogioDoTeste implements Relogio {
  RelogioDoTeste(this.async, this.inicio);

  final FakeAsync async;
  final DateTime inicio;

  @override
  DateTime agora() => inicio.add(async.elapsed);
}

final class FonteEditavel implements FontePontos {
  Result<List<Ponto>> Function() resposta = () => const Ok([]);
  int consultas = 0;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const [];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    consultas++;
    return resposta();
  }
}

Ponto _ponto(String id, {String? endereco}) => Ponto(
  id: id,
  nome: id,
  categoria: Categoria.bar,
  local: const Coordenada(-23.56, -46.65),
  endereco: endereco,
);

typedef _Evento = ({String nome, Map<String, dynamic> dados});

void main() {
  const consulta = '/v1/pontos/stream?lat=-23.5614&lng=-46.6559';
  // 16h58 em São Paulo: o Bar do Pátio abre às 17h
  final inicio = DateTime.utc(2026, 12, 27, 19, 58);
  late List<String> log;
  setUp(() => log = []);

  Handler api(
    Relogio relogio,
    FontePontos fonte, {
    int transmissoes = 500,
    Duration intervalo = const Duration(seconds: 15),
  }) {
    final buscar = BuscarPontos(fonte: fonte, relogio: relogio);
    return criarApi(
      buscarPontos: buscar,
      acompanharPontos: AcompanharPontos(buscar, intervalo: intervalo),
      perguntar: Perguntar(buscarPontos: buscar, assistente: null),
      relogio: relogio,
      registrar: log.add,
      transmissoesAbertas: transmissoes,
    );
  }

  Request pedido([String caminho = consulta]) =>
      Request('GET', Uri.parse('http://teste$caminho'));

  /// Abre a transmissão e separa eventos de comentários.
  ({List<_Evento> eventos, List<String> comentarios, _Fim fim}) abrir(
    FakeAsync async,
    Handler h,
  ) {
    final eventos = <_Evento>[];
    final comentarios = <String>[];
    final fim = _Fim();
    late Response r;
    unawaited(Future.sync(() => h(pedido())).then((v) => r = v));
    async.flushMicrotasks();
    expect(r.statusCode, 200);
    expect(r.headers['content-type'], startsWith('text/event-stream'));
    expect(r.context['shelf.io.buffer_output'], isFalse);
    fim.escuta = utf8.decoder.bind(r.read()).listen((bloco) {
      expect(bloco, endsWith('\n\n'));
      final linhas = const LineSplitter().convert(bloco.trim());
      if (linhas.first.startsWith(':')) {
        comentarios.add(linhas.single);
      } else {
        eventos.add((
          nome: linhas[0].substring('event: '.length),
          dados: jsonDecode(
            linhas[1].substring('data: '.length),
          ) as Map<String, dynamic>,
        ));
      }
    }, onDone: () => fim.chegou = true);
    async.flushMicrotasks();
    return (eventos: eventos, comentarios: comentarios, fim: fim);
  }

  test('manda tudo uma vez e depois só o lugar que abriu', () {
    fakeAsync((async) {
      final relogio = RelogioDoTeste(async, inicio);
      final t = abrir(async, api(relogio, FonteDemonstracao(relogio)));
      expect(t.eventos.single.nome, 'completo');
      final pontos = t.eventos.single.dados['pontos'] as List;
      expect(pontos, hasLength(5));
      expect((pontos.first as Map)['aberto'], isFalse);

      async.elapse(const Duration(minutes: 1));
      expect(t.eventos, hasLength(1));
      expect(t.comentarios, hasLength(4));

      async.elapse(const Duration(minutes: 1));
      expect(t.eventos, hasLength(2));
      final mudanca = t.eventos.last;
      expect(mudanca.nome, 'mudanca');
      expect(mudanca.dados['atualizadoEm'], '2026-12-27T20:00:00.000Z');
      expect(mudanca.dados['removidos'], isEmpty);
      final alterado = (mudanca.dados['alterados'] as List).single as Map;
      expect(alterado['id'], 'demo-bar-do-patio');
      expect(alterado['aberto'], isTrue);
      t.fim.escuta.cancel();
    });
  });

  test('lugar novo, alterado e removido', () {
    fakeAsync((async) {
      final fonte = FonteEditavel()
        ..resposta = () => Ok([_ponto('a'), _ponto('b')]);
      final t = abrir(async, api(RelogioDoTeste(async, inicio), fonte));
      fonte.resposta = () => Ok([_ponto('b', endereco: 'Rua X'), _ponto('c')]);
      async.elapse(const Duration(seconds: 15));
      final dados = t.eventos.last.dados;
      expect((dados['alterados'] as List).map((p) => (p as Map)['id']), [
        'b',
        'c',
      ]);
      expect(dados['removidos'], ['a']);

      async.elapse(const Duration(seconds: 15));
      expect(t.eventos, hasLength(2));
      t.fim.escuta.cancel();
    });
  });

  test('quem deixa de escutar para as consultas; o limite é respeitado', () {
    fakeAsync((async) {
      final fonte = FonteEditavel();
      final h = api(RelogioDoTeste(async, inicio), fonte, transmissoes: 1);
      final t = abrir(async, h);
      late Response recusada;
      unawaited(Future.sync(() => h(pedido())).then((r) => recusada = r));
      async.flushMicrotasks();
      expect(recusada.statusCode, 503);

      t.fim.escuta.cancel();
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
      final consultas = fonte.consultas;
      async.elapse(const Duration(minutes: 5));
      expect(fonte.consultas, consultas);
    });
  });

  test('pedidos ao mesmo tempo não passam do máximo', () {
    fakeAsync((async) {
      final h = api(
        RelogioDoTeste(async, inicio),
        _FonteLenta()..lenta = true,
        transmissoes: 2,
      );
      final status = <int>[];
      for (var i = 0; i < 5; i++) {
        unawaited(
          Future.sync(() => h(pedido())).then((r) {
            status.add(r.statusCode);
            r.read().listen((_) {});
          }),
        );
      }
      async.elapse(const Duration(seconds: 5));
      expect(status, [503, 503, 503, 200, 200]);
    });
  });

  test('fechar durante uma consulta também para tudo', () {
    fakeAsync((async) {
      final fonte = _FonteLenta();
      final t = abrir(async, api(RelogioDoTeste(async, inicio), fonte));
      fonte.lenta = true;
      async.elapse(const Duration(seconds: 15));
      t.fim.escuta.cancel();
      async.elapse(const Duration(minutes: 1));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('se a fonte cai no meio, a transmissão termina', () {
    fakeAsync((async) {
      final fonte = FonteEditavel();
      final t = abrir(async, api(RelogioDoTeste(async, inicio), fonte));
      fonte.resposta = () => const Erro(FonteIndisponivel('fora do ar'));
      async.elapse(const Duration(seconds: 15));
      expect(t.fim.chegou, isTrue);
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('defeito no meio encerra e registra só o tipo', () {
    fakeAsync((async) {
      final fonte = FonteEditavel();
      final t = abrir(async, api(RelogioDoTeste(async, inicio), fonte));
      fonte.resposta = () => throw StateError('em -23.5614,-46.6559');
      async.elapse(const Duration(seconds: 15));
      expect(t.fim.chegou, isTrue);
      expect(log, contains('transmissão interrompida StateError'));
      expect(log.join(), isNot(contains('23.5614')));
    });
  });

  test('parâmetro inválido e fonte fora do ar respondem erro comum', () async {
    final relogio = _Parado(inicio);
    final fonte = FonteEditavel()
      ..resposta = () => const Erro(FonteIndisponivel('fora do ar'));
    final h = api(relogio, fonte);
    expect((await h(pedido('/v1/pontos/stream?lat=1'))).statusCode, 400);
    expect((await h(pedido())).statusCode, 503);
    expect(log.first, startsWith('GET /v1/pontos/stream 400'));
  });

  test('pela rede, o primeiro evento chega sem esperar o próximo', () async {
    final relogio = _Parado(inicio);
    final servidor = await io.serve(
      api(relogio, FonteDemonstracao(relogio)),
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(() => servidor.close(force: true));
    final cliente = HttpClient();
    addTearDown(() => cliente.close(force: true));
    final r = await (await cliente.getUrl(
      Uri.parse('http://127.0.0.1:${servidor.port}$consulta'),
    )).close();
    final primeiro = await utf8.decoder.bind(r).first;
    expect(primeiro, startsWith('event: completo\n'));
  });

  test(
    'pela rede, fechar a conexão libera a vaga e para as consultas',
    () async {
      final fonte = FonteEditavel();
      final servidor = await io.serve(
        api(
          _Parado(inicio),
          fonte,
          transmissoes: 1,
          intervalo: const Duration(milliseconds: 5),
        ),
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => servidor.close(force: true));
      final endereco = Uri.parse('http://127.0.0.1:${servidor.port}$consulta');
      Future<(HttpClient, HttpClientResponse)> conectar() async {
        final cliente = HttpClient();
        return (cliente, await (await cliente.getUrl(endereco)).close());
      }

      final (primeiro, aberta) = await conectar();
      await utf8.decoder.bind(aberta).first;
      final (segundo, recusada) = await conectar();
      expect(recusada.statusCode, 503);
      segundo.close(force: true);
      primeiro.close(force: true);

      var status = 503;
      for (var i = 0; i < 100 && status == 503; i++) {
        final (cliente, r) = await conectar();
        status = r.statusCode;
        cliente.close(force: true);
        if (status == 503) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      }
      expect(status, 200);
    },
  );

  test('horário: abre, fecha e vira a meia-noite', () {
    const h = Horario(
      fusoMinutos: -180,
      periodos: [Periodo(dia: 7, abre: 22 * 60, fecha: 2 * 60)],
    );
    // Hora local de São Paulo; 27/12/2026 é domingo
    bool aberto(int dia, int hora, [int minuto = 0]) =>
        h.abertoEm(DateTime.utc(2026, 12, dia, hora + 3, minuto));
    expect(aberto(27, 21, 59), isFalse);
    expect(aberto(27, 22), isTrue);
    expect(aberto(28, 1, 59), isTrue);
    expect(aberto(28, 2), isFalse);
    expect(aberto(27, 1), isFalse);
  });
}

final class _Fim {
  late StreamSubscription<String> escuta;
  bool chegou = false;
}

final class _Parado implements Relogio {
  const _Parado(this.hora);

  final DateTime hora;

  @override
  DateTime agora() => hora;
}

final class _FonteLenta implements FontePontos {
  bool lenta = false;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const [];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) => lenta
      ? Future.delayed(const Duration(seconds: 5), () => const Ok([]))
      : Future.value(const Ok([]));
}
