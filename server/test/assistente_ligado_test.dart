import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../bin/assistente.dart';

void main() {
  String? modelo(Map<String, String> ambiente) => criarAssistente(
    ambiente,
    MockClient((_) async => http.Response('', 500)),
    (_) {},
  )?.modelo;

  test('sem ANTHROPIC_API_KEY, não há assistente com IA', () {
    expect(modelo(const {}), isNull);
    expect(modelo(const {'ANTHROPIC_API_KEY': ' '}), isNull);
    expect(modelo(const {'CHAT_MODEL': 'x'}), isNull);
  });

  test('o modelo vem de CHAT_MODEL ou é o padrão', () {
    const chave = {'ANTHROPIC_API_KEY': 'de-teste'};
    expect(modelo(chave), 'claude-haiku-5-5');
    expect(modelo({...chave, 'CHAT_MODEL': 'outro'}), 'outro');
  });
}
