import 'package:riverpod/riverpod.dart';

import '../domain/ponto_interesse.dart';

/// O que a pessoa fez com um lugar do mapa.
enum Escolha { abriu, foiAte }

/// Chamado a cada escolha, para o app aprender com ela. Ligado em `app/`.
final aoEscolherProvider = Provider<void Function(PontoInteresse, Escolha)>(
  (ref) => (_, _) {},
);

/// Lugares que combinam com a pessoa, pela memória dela. As bolhas deles ganham
/// uma borda de destaque. Ligado em `app/`.
final lugaresDoGostoProvider = Provider<Set<String>>((ref) => const {});

/// Os favoritos da pessoa. As bolhas deles ganham um coração. Ligado em `app/`.
final lugaresFavoritosProvider = Provider<Set<String>>((ref) => const {});
