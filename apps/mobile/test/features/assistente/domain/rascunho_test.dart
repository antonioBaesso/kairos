import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/rascunho.dart';

void main() {
  String juntar(String rascunho, String ditado, [int limite = 500]) =>
      juntarDitado(rascunho, ditado, limite: limite);

  test('o ditado vem depois do que já estava escrito', () {
    expect(juntar('', ' um bar calmo '), 'um bar calmo');
    expect(juntar('Hoje quero ', 'um bar'), 'Hoje quero um bar');
    expect(juntar('Hoje quero ', '  '), 'Hoje quero ');
  });

  test('o que passa do limite sai em palavra inteira, nunca do rascunho', () {
    expect(juntar('', 'um bar calmo', 12), 'um bar calmo');
    expect(juntar('', 'um bar calmo', 11), 'um bar');
    expect(juntar('Hoje', 'um bar calmo', 12), 'Hoje um bar');
    expect(juntar('Hoje ', 'restaurante', 8), 'Hoje ');
    expect(juntar('', '🎉🎉 🎉🎉', 7), '🎉🎉');
  });
}
