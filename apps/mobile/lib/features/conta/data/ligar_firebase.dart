import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:kairos/core/configuracao.dart';

/// Liga o Firebase com os valores da compilação, sem arquivo no repositório.
Future<FirebaseAuth> ligarFirebase(ContaNoFirebase conta) async {
  final app = Firebase.apps.isEmpty
      ? await Firebase.initializeApp(options: opcoesDoFirebase(conta))
      : Firebase.app();
  return FirebaseAuth.instanceFor(app: app);
}

FirebaseOptions opcoesDoFirebase(ContaNoFirebase conta) => FirebaseOptions(
  apiKey: conta.chave,
  appId: conta.app,
  // É o número do projeto, a segunda parte do id do app
  messagingSenderId: conta.app.split(':')[1],
  projectId: conta.projeto,
);
