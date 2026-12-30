import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/application/planejar.dart';
import 'package:server/data/planejador_groq.dart';
import 'package:test/test.dart';

import '../bin/roteiro.dart';

void main() {
  Planejar? ligar(Map<String, String> ambiente) => criarPlanejar(
    ambiente,
    MockClient((_) async => http.Response('', 500)),
    (_) {},
  );

  test('só GROQ_API_KEY liga a IA', () {
    expect(ligar(const {}), isNull);
    expect(ligar(const {'GROQ_API_KEY': ' '}), isNull);
    expect(ligar(const {'GROQ_MODEL': 'x'}), isNull);
    expect(ligar(const {'ANTHROPIC_API_KEY': 'de-teste'}), isNull);
    expect(ligar(const {'GROQ_API_KEY': 'de-teste'}), isNotNull);
  });

  test('a demonstração não usa a IA, nem com a chave', () {
    expect(ligar(const {'GROQ_API_KEY': 'de-teste', 'DEMO': 'true'}), isNull);
  });

  test('o modelo vem de GROQ_MODEL ou é o padrão', () {
    String modelo(Map<String, String> ambiente) =>
        (ligar({'GROQ_API_KEY': 'de-teste', ...ambiente})!.planejador
                as PlanejadorGroq)
            .modelo;
    expect(modelo(const {}), 'openai/gpt-oss-120b');
    expect(modelo(const {'GROQ_MODEL': 'outro'}), 'outro');
  });
}
