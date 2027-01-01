import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Cadastro = ({String uid, String senha, bool verificado});

/// O pacote do Firebase, na memória, com os códigos de erro dele.
class FirebaseFalso extends Fake implements FirebaseAuth {
  final cadastros = <String, _Cadastro>{};
  final _mudancas = StreamController<User?>.broadcast();
  final enviados = <(String, String)>[];
  final tokens = <bool>[];

  /// O idioma em que o e-mail sairia.
  String? idioma;
  final idiomas = <String?>[];

  @override
  Future<void> setLanguageCode(String? languageCode) async =>
      idioma = languageCode;

  /// Todo pedido falha com este código.
  String? codigo;

  @override
  PessoaFalsa? currentUser;

  void conferir() {
    if (codigo case final codigo?) throw FirebaseAuthException(code: codigo);
  }

  void mudou(PessoaFalsa? pessoa) => _mudancas.add(currentUser = pessoa);

  @override
  Stream<User?> userChanges() => Stream.multi((ouvinte) {
    ouvinte.add(currentUser);
    final s = _mudancas.stream.listen(ouvinte.add);
    ouvinte.onCancel = s.cancel;
  });

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    conferir();
    if (!email.contains('@')) {
      throw FirebaseAuthException(code: 'invalid-email');
    }
    if (password.length < 8) throw FirebaseAuthException(code: 'weak-password');
    if (cadastros.containsKey(email)) {
      throw FirebaseAuthException(code: 'email-already-in-use');
    }
    cadastros[email] = (
      uid: 'uid-${cadastros.length + 1}',
      senha: password,
      verificado: false,
    );
    return _entrar(email);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    conferir();
    if (cadastros[email]?.senha != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return _entrar(email);
  }

  UserCredential _entrar(String email) {
    mudou(PessoaFalsa(this, email, cadastros[email]!));
    return _Credencial(currentUser!);
  }

  @override
  Future<void> signOut() async {
    conferir();
    mudou(null);
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    conferir();
    if (!cadastros.containsKey(email)) {
      throw FirebaseAuthException(code: 'user-not-found');
    }
    enviados.add(('senha', email));
    idiomas.add(idioma);
  }

  void abrirLinkDeVerificacao(String email) => cadastros[email] = (
    uid: cadastros[email]!.uid,
    senha: cadastros[email]!.senha,
    verificado: true,
  );
}

class PessoaFalsa extends Fake implements User {
  PessoaFalsa(this._auth, this.email, this._cadastro);

  final FirebaseFalso _auth;
  final _Cadastro _cadastro;
  bool confirmou = false;

  @override
  final String email;

  @override
  String get uid => _cadastro.uid;

  @override
  bool get emailVerified => _cadastro.verificado;

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    _auth.conferir();
    _auth.enviados.add(('verificação', email));
    _auth.idiomas.add(_auth.idioma);
  }

  @override
  Future<void> reload() async {
    _auth.conferir();
    final cadastro = _auth.cadastros[email];
    if (cadastro == null) {
      _auth.mudou(null);
      throw FirebaseAuthException(code: 'user-not-found');
    }
    _auth.mudou(PessoaFalsa(_auth, email, cadastro));
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    _auth.conferir();
    _auth.tokens.add(forceRefresh);
    return 'token-de-$uid';
  }

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    _auth.conferir();
    if ((credential as EmailAuthCredential).password != _cadastro.senha) {
      throw FirebaseAuthException(code: 'wrong-password');
    }
    confirmou = true;
    return _Credencial(this);
  }

  @override
  Future<void> delete() async {
    _auth.conferir();
    if (!confirmou) throw FirebaseAuthException(code: 'requires-recent-login');
    _auth.cadastros.remove(email);
    _auth.mudou(null);
  }
}

class _Credencial extends Fake implements UserCredential {
  _Credencial(this.user);

  @override
  final User user;
}
