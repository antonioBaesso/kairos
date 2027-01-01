import 'package:riverpod/riverpod.dart';

import '../domain/convite.dart';
import 'minha_conta.dart';

final repositorioConviteProvider = Provider<RepositorioConvite>(
  (ref) => throw StateError('repositorioConviteProvider precisa ser injetado'),
);

/// A tela já mostra o mapa, e as contas não são de mentira. Ligado em `app/`.
final momentoDoConviteProvider = Provider<bool>((ref) => false);

/// Nulo enquanto não se sabe. Depois, se este é o caso de convidar a pessoa a
/// entrar. Vale uma vez por abertura: quem saiu da conta agora já decidiu.
final conviteProvider = NotifierProvider<Convite, bool?>(Convite.new);

final class Convite extends Notifier<bool?> {
  @override
  bool? build() {
    ref
      ..listen(minhaContaProvider, (_, _) => _decidir(), fireImmediately: true)
      ..listen(momentoDoConviteProvider, (_, _) => _decidir());
    return stateOrNull;
  }

  Future<void> _decidir() async {
    switch (ref.read(minhaContaProvider)) {
      case ContaCarregando():
        return;
      case ComConta():
        // No primeiro aviso, o estado ainda não existe
        await null;
        if (ref.mounted) state = false;
      case ContaIndisponivel():
        return;
      case SemConta():
        if (!ref.read(momentoDoConviteProvider)) return;
        final recusou = await ref.read(repositorioConviteProvider).recusado();
        if (ref.mounted) state ??= !recusou;
    }
  }

  /// Já foi mostrado nesta abertura.
  void visto() => state = false;

  Future<void> naoMostrarMais() =>
      ref.read(repositorioConviteProvider).recusar();
}
