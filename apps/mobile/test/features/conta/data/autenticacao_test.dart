import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/conta/data/autenticacao_desligada.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/data/autenticacao_firebase.dart';
import 'package:kairos/features/conta/data/ligar_firebase.dart';
import 'package:kairos/features/conta/domain/conta.dart';

import '../../../apoio/contrato_autenticacao.dart';
import '../../../apoio/firebase_falso.dart';

void main() {
  group('falsa', () {
    contratoDaAutenticacao(() {
      final falsa = AutenticacaoFalsa();
      return (
        autenticacao: falsa,
        abrirLink: falsa.abrirLinkDeVerificacao,
        derrubar: (motivo) => falsa.motivo = motivo,
      );
    });
  });

  group('Firebase', () {
    contratoDaAutenticacao(() {
      final firebase = FirebaseFalso();
      return (
        autenticacao: AutenticacaoFirebase(() async => firebase),
        abrirLink: firebase.abrirLinkDeVerificacao,
        derrubar: (motivo) => firebase.codigo = switch (motivo) {
          MotivoSemConta.semConexao => 'network-request-failed',
          MotivoSemConta.muitasTentativas => 'too-many-requests',
          MotivoSemConta.cancelada => 'web-context-canceled',
          _ => 'internal-error',
        },
      );
    });

    late FirebaseFalso firebase;
    late AutenticacaoFirebase a;
    setUp(() {
      firebase = FirebaseFalso();
      a = AutenticacaoFirebase(() async => firebase);
    });

    test('criar pede o e-mail de confirmação', () async {
      await a.criar(email, senha);
      expect(firebase.enviados, [('verificação', email)]);
    });

    test(
      'todo e-mail sai no idioma da pessoa, mesmo depois de trocá-lo',
      () async {
        addTearDown(() => idiomaAtual = Idioma.portugues);
        await a.criar(email, senha);
        await a.reenviarVerificacao();
        idiomaAtual = Idioma.ingles;
        await a.reenviarVerificacao();
        await a.recuperarSenha(email);
        expect(firebase.idiomas, ['pt-BR', 'pt-BR', 'en', 'en']);
      },
    );

    test('confirmado o e-mail, o token é trocado uma vez', () async {
      await a.criar(email, senha);
      await a.atualizar();
      expect(firebase.tokens, isEmpty);
      firebase.abrirLinkDeVerificacao(email);
      await a.atualizar();
      await a.atualizar();
      expect(firebase.tokens, [true]);
    });

    test('só liga no primeiro uso, e tenta de novo se falhar', () async {
      var vezes = 0;
      final a = AutenticacaoFirebase(() async {
        if (++vezes == 1) throw FirebaseAuthException(code: 'internal-error');
        return firebase;
      });
      expect(vezes, 0);
      final vistas = <String?>[];
      final s = a.sessao.listen((c) => vistas.add(c?.email));
      addTearDown(s.cancel);
      await pumpEventQueue();
      expect(vistas, [null]);
      expect(await a.criar(email, senha), isA<Ok<Conta>>());
      // Quem já esperava a sessão fica sabendo
      await pumpEventQueue();
      expect(vistas.last, email);
      expect(vezes, 2);
    });
  });

  test('cada código do Firebase vira um motivo', () {
    for (final (codigos, motivo) in [
      (
        ['email-already-in-use', 'EMAIL_ALREADY_IN_USE'],
        MotivoSemConta.emailEmUso,
      ),
      (['invalid-email'], MotivoSemConta.emailInvalido),
      (
        ['weak-password', 'password-does-not-meet-requirements'],
        MotivoSemConta.senhaFraca,
      ),
      (
        [
          'wrong-password',
          'invalid-credential',
          'INVALID_LOGIN_CREDENTIALS',
          'user-not-found',
          'user-disabled',
        ],
        MotivoSemConta.credencialInvalida,
      ),
      (['unverified-email'], MotivoSemConta.emailNaoVerificado),
      (['network-request-failed'], MotivoSemConta.semConexao),
      (
        ['too-many-requests', 'quota-exceeded'],
        MotivoSemConta.muitasTentativas,
      ),
      (['requires-recent-login'], MotivoSemConta.sessaoExpirada),
      (['user-cancelled'], MotivoSemConta.cancelada),
      (
        ['operation-not-allowed', 'invalid-api-key'],
        MotivoSemConta.indisponivel,
      ),
      (['um-codigo-novo'], MotivoSemConta.foraDoAr),
    ]) {
      for (final codigo in codigos) {
        expect(
          motivoDoFirebase(codigo, Pedido.comSenha),
          motivo,
          reason: codigo,
        );
      }
    }
  });

  test('conta apagada ou desativada com a sessão aberta pede para entrar', () {
    for (final codigo in [
      'user-not-found',
      'user-disabled',
      'user-token-expired',
    ]) {
      expect(
        motivoDoFirebase(codigo, Pedido.daSessao),
        MotivoSemConta.sessaoExpirada,
      );
    }
  });

  test('o número do projeto sai do id do app', () {
    final o = opcoesDoFirebase(
      const ContaNoFirebase(
        projeto: 'kairos-teste',
        chave: 'chave',
        app: '1:456:android:abc',
      ),
    );
    expect(o.messagingSenderId, '456');
    expect(o.projectId, 'kairos-teste');
  });

  test('desligada não aceita nada e diz por quê', () async {
    const a = AutenticacaoDesligada();
    final falha = falhaDeConta(MotivoSemConta.indisponivel);
    expect(a.disponivel, isFalse);
    expect(await a.sessao.first, isNull);
    for (final r in [
      await a.criar(email, senha),
      await a.entrar(email, senha),
      await a.sair(),
      await a.recuperarSenha(email),
      await a.reenviarVerificacao(),
      await a.atualizar(),
      await a.token(),
      await a.confirmarSenha(senha),
      await a.excluir(),
    ]) {
      expect(r, falha);
    }
  });
}
