import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/conta/domain/conta.dart';

void main() {
  test('o e-mail perde espaços e maiúsculas', () {
    expect(normalizarEmail('  Ana@Exemplo.COM '), 'ana@exemplo.com');
  });

  test('só descarta o que não tem jeito de e-mail', () {
    for (final bom in ['a@b.co', ' Ana.Maria+x@sub.exemplo.com.br ']) {
      expect(pareceEmail(bom), isTrue, reason: bom);
    }
    for (final ruim in [
      '',
      'ana',
      'ana@',
      '@b.co',
      'a@b',
      'a b@c.com',
      'a@b..c',
    ]) {
      expect(pareceEmail(ruim), isFalse, reason: ruim);
    }
  });

  test('a senha precisa de 8 caracteres', () {
    expect(senhaCabe('1234567'), isFalse);
    expect(senhaCabe('12345678'), isTrue);
  });

  test('todo motivo tem texto nas duas línguas', () {
    final textos = <String>{};
    for (final lingua in Idioma.values) {
      idiomaAtual = lingua;
      textos.addAll([
        for (final m in MotivoSemConta.values) FalhaConta(m).mensagem,
      ]);
    }
    idiomaAtual = Idioma.portugues;
    expect(textos, hasLength(MotivoSemConta.values.length * 2));
    expect(textos, isNot(contains('')));
  });

  test('a conta escrita num registro não mostra o e-mail', () {
    const c = Conta(id: 'x', email: 'ana@exemplo.com', verificado: true);
    expect('$c', isNot(contains('ana')));
  });
}
