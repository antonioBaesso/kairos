import 'package:riverpod/riverpod.dart';

import '../domain/ponto_interesse.dart';

/// O que a pessoa fez com um lugar do mapa.
enum Escolha { abriu, foiAte }

/// Chamado a cada escolha, para o app aprender com ela. Ligado em `app/`.
final aoEscolherProvider = Provider<void Function(PontoInteresse, Escolha)>(
  (ref) => (_, _) {},
);
