import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

import '../domain/autenticacao.dart';
import '../domain/conta.dart';

/// O Firebase Authentication. Senha e e-mail vão do aparelho direto para ele.
final class AutenticacaoFirebase implements Autenticacao {
  /// [abrir] liga o Firebase no primeiro uso, e não na abertura do app.
  AutenticacaoFirebase(this._abrir);

  final Future<FirebaseAuth> Function() _abrir;
  Future<FirebaseAuth>? _aberto;
  final _ligado = Completer<FirebaseAuth>();

  /// Uma falha ao ligar não impede de tentar de novo.
  Future<FirebaseAuth> get _auth => _aberto ??= _abrir()
      .then((auth) {
        if (!_ligado.isCompleted) _ligado.complete(auth);
        return auth;
      })
      .onError<Object>((e, p) {
        _aberto = null;
        Error.throwWithStackTrace(e, p);
      });

  @override
  bool get disponivel => true;

  @override
  Stream<Conta?> get sessao => Stream.multi((ouvinte) {
    StreamSubscription<Conta?>? mudancas;
    ouvinte.onCancel = () => mudancas?.cancel();
    _ligado.future.then((auth) {
      if (!ouvinte.hasListener) return;
      // Ao contrário de authStateChanges, também avisa do e-mail confirmado
      mudancas = auth
          .userChanges()
          .map(_conta)
          .listen(ouvinte.add, onError: ouvinte.addError);
    });
    // Sem o provedor, a pessoa usa o app como quem não entrou, até uma nova
    // tentativa conseguir ligá-lo
    _auth.then<void>((_) {}, onError: (Object _) => ouvinte.add(null));
  });

  static Conta? _conta(User? u) => u == null
      ? null
      : Conta(id: u.uid, email: u.email ?? '', verificado: u.emailVerified);

  @override
  Future<Result<Conta>> criar(String email, String senha) =>
      _tentar(Pedido.comSenha, (auth) async {
        final r = await auth.createUserWithEmailAndPassword(
          email: normalizarEmail(email),
          password: senha,
        );
        try {
          await _noIdioma(auth);
          await r.user!.sendEmailVerification();
        } on FirebaseAuthException {
          // A conta já existe; a pessoa pede outro e-mail na tela dela
        }
        return _conta(r.user)!;
      });

  @override
  Future<Result<Conta>> entrar(String email, String senha) =>
      _tentar(Pedido.comSenha, (auth) async {
        final r = await auth.signInWithEmailAndPassword(
          email: normalizarEmail(email),
          password: senha,
        );
        return _conta(r.user)!;
      });

  @override
  Future<Result<void>> sair() =>
      _tentar(Pedido.daSessao, (auth) => auth.signOut());

  @override
  Future<Result<void>> recuperarSenha(String email) async {
    final r = await _tentar<void>(Pedido.comSenha, (auth) async {
      await _noIdioma(auth);
      await auth.sendPasswordResetEmail(email: normalizarEmail(email));
    });
    // "Não existe" e "pronto" são a mesma resposta
    return r == const Erro<void>(FalhaConta(MotivoSemConta.credencialInvalida))
        ? const Ok(null)
        : r;
  }

  @override
  Future<Result<void>> reenviarVerificacao() =>
      _tentar(Pedido.daSessao, (auth) async {
        await _noIdioma(auth);
        await _pessoa(auth).sendEmailVerification();
      });

  @override
  Future<Result<Conta?>> atualizar() => _tentar(Pedido.daSessao, (auth) async {
    final antes = auth.currentUser;
    if (antes == null) return null;
    await antes.reload();
    final depois = auth.currentUser;
    // O token guardado ainda diria ao servidor que falta confirmar
    if (depois != null && depois.emailVerified && !antes.emailVerified) {
      await depois.getIdToken(true);
    }
    return _conta(depois);
  });

  @override
  Future<Result<String>> token({bool novo = false}) => _tentar(
    Pedido.daSessao,
    (auth) async =>
        await _pessoa(auth).getIdToken(novo) ??
        (throw FirebaseAuthException(code: 'no-current-user')),
  );

  @override
  Future<Result<void>> confirmarSenha(String senha) =>
      _tentar(Pedido.comSenha, (auth) {
        final pessoa = _pessoa(auth);
        return pessoa.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: pessoa.email ?? '',
            password: senha,
          ),
        );
      });

  @override
  Future<Result<void>> excluir() =>
      _tentar(Pedido.daSessao, (auth) => _pessoa(auth).delete());

  /// Sem isto, o e-mail sai no idioma do projeto, e não no da pessoa.
  static Future<void> _noIdioma(FirebaseAuth auth) =>
      auth.setLanguageCode(tr('en', 'pt-BR'));

  static User _pessoa(FirebaseAuth auth) =>
      auth.currentUser ??
      (throw FirebaseAuthException(code: 'no-current-user'));

  /// A mensagem do provedor pode repetir o e-mail: daqui só sai o motivo.
  Future<Result<T>> _tentar<T>(
    Pedido pedido,
    Future<T> Function(FirebaseAuth auth) fazer,
  ) async {
    try {
      return Ok(await fazer(await _auth));
    } on FirebaseException catch (e) {
      return Erro(FalhaConta(motivoDoFirebase(e.code, pedido)));
    } on PlatformException {
      return const Erro(FalhaConta(MotivoSemConta.foraDoAr));
    }
  }
}

/// O mesmo código quer dizer coisas diferentes conforme o que se pediu.
enum Pedido { comSenha, daSessao }

MotivoSemConta motivoDoFirebase(String codigo, Pedido pedido) => switch (codigo
    .toLowerCase()
    .replaceAll('_', '-')) {
  'email-already-in-use' => MotivoSemConta.emailEmUso,
  'invalid-email' || 'missing-email' => MotivoSemConta.emailInvalido,
  'weak-password' ||
  'missing-password' ||
  'password-does-not-meet-requirements' => MotivoSemConta.senhaFraca,
  'wrong-password' ||
  'invalid-credential' ||
  'invalid-login-credentials' => MotivoSemConta.credencialInvalida,
  // Desativada ou inexistente: quem tenta entrar não fica sabendo qual
  'user-not-found' || 'user-disabled' =>
    pedido == Pedido.comSenha
        ? MotivoSemConta.credencialInvalida
        : MotivoSemConta.sessaoExpirada,
  'user-token-expired' ||
  'invalid-user-token' ||
  'requires-recent-login' ||
  'user-mismatch' ||
  'no-current-user' => MotivoSemConta.sessaoExpirada,
  'unverified-email' => MotivoSemConta.emailNaoVerificado,
  'network-request-failed' => MotivoSemConta.semConexao,
  'too-many-requests' || 'quota-exceeded' => MotivoSemConta.muitasTentativas,
  'web-context-canceled' ||
  'web-context-cancelled' ||
  'user-cancelled' => MotivoSemConta.cancelada,
  'operation-not-allowed' ||
  'admin-restricted-operation' ||
  'invalid-api-key' ||
  'app-not-authorized' ||
  'configuration-not-found' => MotivoSemConta.indisponivel,
  _ => MotivoSemConta.foraDoAr,
};
