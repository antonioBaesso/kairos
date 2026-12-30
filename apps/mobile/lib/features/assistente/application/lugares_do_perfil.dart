import 'package:riverpod/riverpod.dart';

import '../domain/perfil.dart';
import 'conversa.dart';
import 'memoria.dart';

/// Os lugares do mapa que combinam com a pessoa, pelo que ela contou e pelo que
/// costuma escolher. A mesma medida da sugestão do mapa.
final lugaresDoPerfilProvider = Provider<Set<String>>((ref) {
  final perfil = Perfil.de(ref.watch(memoriaProvider));
  if (perfil.semGostos) return const {};
  return {
    for (final l in ref.watch(noMapaProvider).lugares)
      if (perfil.com(l) case final afinidade?
          when afinidade.nota >= Perfil.minimo)
        l.id,
  };
});
