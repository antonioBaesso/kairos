import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';

void main() {
  test('conta como o servidor: um emoji simples é um caractere', () {
    expect(textoCabe('  '), isFalse);
    expect(textoCabe('🌙' * 500), isTrue);
    expect(textoCabe('🌙' * 501), isFalse);
    expect(apelidoCabe(' A '), isFalse);
    expect(apelidoCabe('Jó'), isTrue);
    expect(apelidoCabe('a' * 31), isFalse);
  });

  test('toda falha tem mensagem, e ela acompanha o idioma', () {
    addTearDown(() => idiomaAtual = Idioma.portugues);
    for (final motivo in MotivoSemComentario.values) {
      final falha = FalhaComentarios(motivo);
      idiomaAtual = Idioma.portugues;
      final antes = falha.mensagem;
      idiomaAtual = Idioma.ingles;
      expect(antes, isNotEmpty);
      expect(falha.mensagem, isNot(antes));
    }
  });
}
