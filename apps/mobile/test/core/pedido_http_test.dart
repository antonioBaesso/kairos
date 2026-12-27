import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kairos/core/pedido_http.dart';

void main() {
  final endereco = Uri.parse('https://api.exemplo.com/x');

  for (final (nome, corpoPreso) in [
    ('sem resposta', false),
    ('com a resposta parada no meio', true),
  ]) {
    test('$nome, desiste no prazo e fecha a conexão', () {
      fakeAsync((async) {
        var fechou = false;
        Object? erro;
        final cliente = MockClient.streaming((pedido, _) {
          (pedido as http.Abortable).abortTrigger!.then((_) => fechou = true);
          return corpoPreso
              ? Future.value(
                  http.StreamedResponse(
                    StreamController<List<int>>().stream,
                    200,
                  ),
                )
              : Completer<http.StreamedResponse>().future;
        });
        pedirComPrazo(
          cliente,
          'GET',
          endereco,
          prazo: const Duration(seconds: 10),
        ).then<void>(
          (_) {},
          onError: (Object e) {
            erro = e;
          },
        );
        async.elapse(const Duration(seconds: 9));
        expect([erro, fechou], [null, false]);
        async.elapse(const Duration(seconds: 1));
        expect(erro, isA<TimeoutException>());
        expect(fechou, isTrue);
      });
    });
  }

  test('manda o corpo em JSON', () async {
    final r = await pedirComPrazo(
      MockClient((p) async => http.Response('${p.method} ${p.body}', 200)),
      'POST',
      endereco,
      prazo: const Duration(seconds: 1),
      json: {'a': 1},
    );
    expect(r.body, 'POST {"a":1}');
  });
}
