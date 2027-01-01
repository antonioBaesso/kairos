import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../application/levar_comentarios.dart';

/// Fica na tela da conta. Sem comentários no aparelho, não aparece.
class LevarOsComentarios extends ConsumerWidget {
  const LevarOsComentarios({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    final controle = ref.read(levarComentariosProvider.notifier);
    return switch (ref.watch(levarComentariosProvider)) {
      NadaALevar() => const SizedBox.shrink(),
      Levou(:final quantos) => Semantics(
        container: true,
        liveRegion: true,
        child: Text(
          quantos == 1
              ? tr(
                  'Your comment is now in your account.',
                  'O seu comentário agora está na sua conta.',
                )
              : tr(
                  'Your $quantos comments are now in your account.',
                  'Os seus $quantos comentários agora estão na sua conta.',
                ),
          style: textos.bodyMedium,
        ),
      ),
      PodeLevar(
        :final quantos,
        :final perguntar,
        :final levando,
        :final falha,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Espacos.sm,
          children: [
            if (perguntar) ...[
              Semantics(
                header: true,
                child: Text(
                  tr(
                    'Bring the comments from this phone to your account?',
                    'Levar seus comentários deste aparelho para sua conta?',
                  ),
                  style: textos.titleMedium,
                ),
              ),
              Text(
                quantos == 1
                    ? tr(
                        'You wrote one without signing in. In your account, you can edit or delete it on any phone. It cannot go back.',
                        'Você escreveu um sem entrar na conta. Nela, dá para '
                            'editá-lo ou apagá-lo em qualquer celular. Não dá '
                            'para voltar atrás.',
                      )
                    : tr(
                        'You wrote $quantos without signing in. In your account, you can edit or delete them on any phone. They cannot go back.',
                        'Você escreveu $quantos sem entrar na conta. Nela, dá '
                            'para editá-los ou apagá-los em qualquer celular. '
                            'Não dá para voltar atrás.',
                      ),
                style: textos.bodyMedium,
              ),
            ],
            if (falha != null)
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(falha.mensagem, style: textos.bodyMedium),
              ),
            FilledButton.tonal(
              onPressed: levando ? null : controle.levar,
              child: Text(
                levando
                    ? tr('Bringing them…', 'Levando…')
                    : falha != null
                    ? tr('Try again', 'Tentar de novo')
                    : tr(
                        'Bring comments from this phone',
                        'Levar comentários deste aparelho',
                      ),
                textAlign: TextAlign.center,
              ),
            ),
            if (perguntar)
              TextButton(
                onPressed: levando ? null : controle.agoraNao,
                child: Text(tr('Not now', 'Agora não')),
              ),
          ],
        ),
    };
  }
}
