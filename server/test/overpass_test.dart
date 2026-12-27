import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/data/overpass.dart';
import 'package:test/test.dart';

void main() {
  late List<String> pedidos;
  late List<String> log;
  late List<Duration> pausas;
  setUp(() => (pedidos, log, pausas) = ([], [], []));

  Future<http.Response?> consultar(List<int?> respostas) => consultarOverpass(
    MockClient((p) async {
      pedidos.add(p.url.host);
      final status = respostas[pedidos.length - 1];
      if (status == null) throw http.ClientException('caiu', p.url);
      return http.Response('{}', status);
    }),
    'consulta',
    registrar: log.add,
    pausar: (tempo) async => pausas.add(tempo),
  );

  test('quando o principal responde, só ele é usado', () async {
    expect((await consultar([200]))?.statusCode, 200);
    expect(pedidos, ['overpass-api.de']);
  });

  test('recusado pelo principal, passa para a reserva e insiste', () async {
    expect((await consultar([429, 504, 200]))?.statusCode, 200);
    expect(pedidos, [
      'overpass-api.de',
      'overpass.private.coffee',
      'overpass.private.coffee',
    ]);
    expect(pausas, [const Duration(seconds: 1)]);
    expect(log.first, contains('status 429'));
  });

  test('sem ninguém para responder, desiste e diz os motivos', () async {
    expect(await consultar([null, ...List.filled(6, 504)]), isNull);
    expect(pedidos, hasLength(7));
    expect(log, hasLength(7));
    expect(log.first, contains('sem conexão'));
  });
}
