import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/conta/domain/autenticacao.dart';
import 'package:kairos/features/conta/domain/conta.dart';

/// O que os dois provedores respondem por conta própria.
Matcher falhaDeConta(MotivoSemConta motivo) =>
    isA<Erro<Object?>>().having((e) => e.falha, 'falha', FalhaConta(motivo));

const email = 'ana@exemplo.com';
const senha = 'senha-longa';

/// O que as telas esperam de qualquer provedor.
void contratoDaAutenticacao(
  ({
    Autenticacao autenticacao,
    void Function(String email) abrirLink,
    void Function(MotivoSemConta motivo) derrubar,
  })
  Function()
  montar,
) {
  late Autenticacao a;
  late void Function(String) abrirLink;
  late void Function(MotivoSemConta) derrubar;
  setUp(() {
    (autenticacao: a, :abrirLink, :derrubar) = montar();
  });

  Conta conta(Result<Conta?> r) => switch (r) {
    Ok(valor: final conta?) => conta,
    _ => fail('esperava uma conta'),
  };

  test('criar normaliza o e-mail e já entra, sem verificar', () async {
    final criada = conta(await a.criar('  Ana@Exemplo.com ', senha));
    expect(criada.email, email);
    expect(criada.verificado, isFalse);
    expect(await a.sessao.first, criada);
  });

  test('criar recusa e-mail em uso, e-mail torto e senha fraca', () async {
    await a.criar(email, senha);
    expect(
      await a.criar('ANA@exemplo.com', senha),
      falhaDeConta(MotivoSemConta.emailEmUso),
    );
    expect(
      await a.criar('ana', senha),
      falhaDeConta(MotivoSemConta.emailInvalido),
    );
    expect(
      await a.criar('bia@exemplo.com', '123'),
      falhaDeConta(MotivoSemConta.senhaFraca),
    );
  });

  test('entrar devolve a mesma conta; o erro não diz se ela existe', () async {
    final criada = conta(await a.criar(email, senha));
    await a.sair();
    expect(await a.sessao.first, isNull);
    for (final (quem, qual) in [(email, 'outra-senha'), ('x@y.com', senha)]) {
      expect(
        await a.entrar(quem, qual),
        falhaDeConta(MotivoSemConta.credencialInvalida),
      );
    }
    expect(conta(await a.entrar(' ANA@exemplo.com', senha)).id, criada.id);
  });

  test('a sessão avisa de cada mudança', () async {
    final vistas = <bool?>[];
    final ouvinte = a.sessao.listen((c) => vistas.add(c?.verificado));
    await pumpEventQueue();
    await a.criar(email, senha);
    abrirLink(email);
    await a.atualizar();
    await a.sair();
    await pumpEventQueue();
    await ouvinte.cancel();
    expect(vistas, [null, false, true, null]);
  });

  test('recuperar a senha responde igual para quem não tem conta', () async {
    await a.criar(email, senha);
    expect(await a.recuperarSenha(email), const Ok<void>(null));
    expect(await a.recuperarSenha('x@y.com'), const Ok<void>(null));
  });

  test(
    'sem ninguém na conta, o que é da conta diz que é preciso entrar',
    () async {
      final fora = falhaDeConta(MotivoSemConta.sessaoExpirada);
      expect(await a.token(), fora);
      expect(await a.reenviarVerificacao(), fora);
      expect(await a.confirmarSenha(senha), fora);
      expect(await a.excluir(), fora);
      expect(await a.atualizar(), const Ok<Conta?>(null));
    },
  );

  test('excluir pede a senha de novo, e a conta deixa de existir', () async {
    await a.criar(email, senha);
    expect(await a.excluir(), falhaDeConta(MotivoSemConta.sessaoExpirada));
    expect(
      await a.confirmarSenha('errada-mesmo'),
      falhaDeConta(MotivoSemConta.credencialInvalida),
    );
    expect(await a.confirmarSenha(senha), isA<Ok<void>>());
    expect(await a.excluir(), isA<Ok<void>>());
    expect(await a.sessao.first, isNull);
    expect(
      await a.entrar(email, senha),
      falhaDeConta(MotivoSemConta.credencialInvalida),
    );
  });

  for (final motivo in [
    MotivoSemConta.semConexao,
    MotivoSemConta.muitasTentativas,
    MotivoSemConta.foraDoAr,
    MotivoSemConta.cancelada,
  ]) {
    test('${motivo.name} vale para todo pedido', () async {
      await a.criar(email, senha);
      derrubar(motivo);
      final falha = falhaDeConta(motivo);
      expect(await a.criar('b@c.com', senha), falha);
      expect(await a.entrar(email, senha), falha);
      expect(await a.recuperarSenha(email), falha);
      expect(await a.reenviarVerificacao(), falha);
      expect(await a.atualizar(), falha);
      expect(await a.token(), falha);
      expect(await a.confirmarSenha(senha), falha);
      expect(await a.excluir(), falha);
      expect(await a.sair(), falha);
      expect((await a.sessao.first)?.email, email);
    });
  }
}
