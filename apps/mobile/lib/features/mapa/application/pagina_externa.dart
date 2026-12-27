import 'package:kairos/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/navegador.dart';

final navegadorProvider = Provider<Navegador>(
  (ref) => throw StateError('navegadorProvider precisa ser injetado'),
);

/// Guarda a falha da última tentativa de abrir cada página.
final paginaExternaProvider = NotifierProvider.autoDispose
    .family<PaginaExterna, Falha?, Uri>(PaginaExterna.new);

final class PaginaExterna extends Notifier<Falha?> {
  PaginaExterna(this._pagina);

  final Uri _pagina;

  @override
  Falha? build() => null;

  Future<void> abrir() async {
    state = null;
    final r = await ref.read(navegadorProvider).abrir(_pagina);
    if (!ref.mounted) return;
    state = switch (r) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
  }
}
