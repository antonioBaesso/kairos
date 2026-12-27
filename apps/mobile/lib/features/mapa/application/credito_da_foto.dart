import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/navegador.dart';

final navegadorProvider = Provider<Navegador>(
  (ref) => throw StateError('navegadorProvider precisa ser injetado'),
);

/// Guarda a falha da última tentativa de abrir a página da foto.
final creditoDaFotoProvider =
    NotifierProvider.autoDispose<CreditoDaFoto, Falha?>(CreditoDaFoto.new);

final class CreditoDaFoto extends Notifier<Falha?> {
  @override
  Falha? build() => null;

  Future<void> abrir(Uri pagina) async {
    state = null;
    final r = await ref.read(navegadorProvider).abrir(pagina);
    if (!ref.mounted) return;
    state = switch (r) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
  }
}
