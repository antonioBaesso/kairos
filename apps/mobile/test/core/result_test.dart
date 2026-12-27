import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';

void main() {
  const falha = FalhaConfiguracao('endereço inválido');

  test('Ok guarda o valor e Erro guarda a falha', () {
    const Result<int> ok = Ok(3);
    const Result<int> erro = Erro(falha);

    expect(ok, isA<Ok<int>>().having((r) => r.valor, 'valor', 3));
    expect(erro, isA<Erro<int>>().having((r) => r.falha, 'falha', falha));
  });

  test('mapear transforma o valor e preserva a falha', () {
    const Result<int> ok = Ok(3);
    const Result<int> erro = Erro(falha);

    expect(ok.mapear((v) => 'n$v'), const Ok('n3'));
    expect(erro.mapear((v) => 'n$v'), const Erro<String>(falha));
  });

  test('igualdade considera o conteúdo', () {
    expect(const Ok(1), isNot(const Ok(2)));
    expect(
      const Erro<int>(falha),
      isNot(const Erro<int>(FalhaConfiguracao('outra'))),
    );
  });

  test('igualdade vale nos dois sentidos', () {
    const Object okNum = Ok<num>(1), okInt = Ok<int>(1);
    const Object erroNum = Erro<num>(falha), erroInt = Erro<int>(falha);

    expect(okNum == okInt, okInt == okNum);
    expect(erroNum == erroInt, erroInt == erroNum);
    expect(okInt, const Ok<int>(1));
  });
}
