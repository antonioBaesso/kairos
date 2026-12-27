import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/lugares_servidor.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';

import '../../../apoio/falsos.dart';

/// Os exemplos de `docs/API.md`: app e servidor seguem o mesmo contrato.
final List<Object?> _exemplos = [
  for (final m in RegExp(
    r'```json\s*(\{.*?\})\s*```',
    dotAll: true,
  ).allMatches(File('../../docs/API.md').readAsStringSync()))
    jsonDecode(m[1]!),
];

void main() {
  late StreamController<List<int>> corpo;
  late List<Result<NovidadeLugares>> recebidas;
  late bool terminou;
  late bool abortado;
  late Uri pedida;
  setUp(() {
    recebidas = [];
    terminou = false;
    abortado = false;
    corpo = StreamController();
  });

  StreamSubscription<void> acompanhar({
    int status = 200,
    Exception? falha,
    Duration demora = Duration.zero,
  }) {
    final cliente = MockClient.streaming((pedido, _) async {
      pedida = pedido.url;
      (pedido as http.Abortable).abortTrigger!.then((_) => abortado = true);
      if (demora > Duration.zero) await Future<void>.delayed(demora);
      if (falha != null) throw falha;
      return http.StreamedResponse(corpo.stream, status);
    });
    return LugaresServidor(cliente, Uri.parse('https://api.exemplo.com'))
        .acompanhar(ondeEstou)
        .listen(recebidas.add, onDone: () => terminou = true);
  }

  void enviar(String texto) => corpo.add(utf8.encode(texto));
  String mensagem() => (recebidas.last as Erro<NovidadeLugares>).falha.mensagem;
  NovidadeLugares novidade(int i) =>
      (recebidas[i] as Ok<NovidadeLugares>).valor;

  test('lista completa, mudança e sinal de vida', () async {
    final escuta = acompanhar();
    enviar(
      'event: completo\ndata: ${jsonEncode(_exemplos[0])}\n\n'
      'event: mudanca\ndata: ${jsonEncode(_exemplos[1])}\n\n'
      ': sem mudanças\n\n'
      'event: futuro\ndata: {}\n\n',
    );
    await pumpEventQueue();
    expect(pedida.path, '/v1/pontos/stream');
    expect(recebidas, hasLength(3));
    final lista = (novidade(0) as ListaCompleta).dados;
    expect(lista.lugares.single.nome, 'Bar do Pátio');
    final mudanca = novidade(1) as LugaresMudaram;
    expect(mudanca.alterados.single.id, 'demo-bar-do-patio');
    expect(mudanca.removidos, {'demo-subsolo'});
    expect(novidade(2), isA<NadaMudou>());

    await escuta.cancel();
    expect(corpo.hasListener, isFalse);
  });

  test('o servidor encerrar termina sem falha', () async {
    acompanhar();
    await pumpEventQueue();
    await corpo.close();
    await pumpEventQueue();
    expect(terminou, isTrue);
    expect(recebidas, isEmpty);
  });

  test('cada problema vira uma falha e termina', () async {
    acompanhar(status: 503);
    await pumpEventQueue();
    expect(mensagem(), contains('fora do ar'));
    expect(terminou, isTrue);

    acompanhar(falha: const SocketException('sem rede'));
    await pumpEventQueue();
    expect(mensagem(), contains('Sem conexão'));

    corpo = StreamController();
    acompanhar();
    enviar('event: completo\ndata: {}\n\n');
    await pumpEventQueue();
    expect(mensagem(), contains('inesperado'));
    expect(corpo.hasListener, isFalse);

    corpo = StreamController();
    acompanhar();
    await pumpEventQueue();
    corpo.addError(http.ClientException('caiu'));
    await pumpEventQueue();
    expect(mensagem(), contains('Sem conexão'));
  });

  test('45 s em silêncio é conexão morta', () {
    fakeAsync((async) {
      corpo = StreamController();
      acompanhar();
      async.elapse(const Duration(seconds: 40));
      enviar(': sem mudanças\n\n');
      async
        ..flushMicrotasks()
        ..elapse(const Duration(seconds: 44));
      expect(terminou, isFalse);
      async.elapse(const Duration(seconds: 1));
      expect(terminou, isTrue);
      expect(mensagem(), contains('demorou'));
      expect(async.pendingTimers, isEmpty);
    });
  });

  test(
    'espera o servidor acordar; sem resposta em 75 s, falha e aborta o pedido',
    () {
      fakeAsync((async) {
        acompanhar(demora: const Duration(seconds: 77));
        async.elapse(const Duration(seconds: 74));
        expect(abortado, isFalse);
        async.elapse(const Duration(seconds: 1));
        expect(mensagem(), contains('demorou'));
        expect(terminou, isTrue);
        expect(abortado, isTrue);
        async.elapse(const Duration(seconds: 2));
        expect(recebidas, hasLength(1));
      });
    },
  );

  test('desistir antes da resposta aborta o pedido', () {
    fakeAsync((async) {
      final escuta = acompanhar(demora: const Duration(seconds: 12));
      async.elapse(const Duration(seconds: 3));
      escuta.cancel();
      async.elapse(const Duration(seconds: 20));
      expect(abortado, isTrue);
      expect(recebidas, isEmpty);
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('pela rede, desistir fecha o soquete', () async {
    // Os testes do Flutter trocam o HTTP por um que recusa tudo
    final antes = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = antes);
    final servidor = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(servidor.close);
    final cliente = http.Client();
    addTearDown(cliente.close);
    final escuta = LugaresServidor(
      cliente,
      Uri.parse('http://127.0.0.1:${servidor.port}'),
    ).acompanhar(ondeEstou).listen((_) {});
    final soquete = await servidor.first;
    final fechou = Completer<void>();
    final pediu = Completer<void>();
    soquete.listen(
      (_) => pediu.isCompleted ? null : pediu.complete(),
      onDone: fechou.complete,
      onError: (_) {},
    );
    await pediu.future;
    await escuta.cancel();
    await expectLater(fechou.future, completes);
    soquete.destroy();
  });
}
