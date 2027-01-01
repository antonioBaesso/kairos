import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import 'falas.dart';

/// Pergunta antes de montar um roteiro. Nenhuma resposta vem marcada.
class BalaoDosFavoritos extends StatelessWidget {
  const BalaoDosFavoritos(
    this.fala, {
    required this.aoResponder,
    required this.aoFechar,
    super.key,
  });

  final FalaDosFavoritos fala;

  /// Nulos quando já houve outra fala depois desta.
  final ValueChanged<bool>? aoResponder;
  final VoidCallback? aoFechar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    Widget opcao(String nome, {required bool usar}) => FilledButton(
      onPressed: switch (aoResponder) {
        null => null,
        final responder => () => responder(usar),
      },
      child: Text(nome, textAlign: TextAlign.center),
    );
    return Balao(
      cor: cores.superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    fala.texto,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
              if (aoFechar != null)
                IconButton(
                  tooltip: tr('Cancel itinerary', 'Cancelar roteiro'),
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(alvoDeToque),
                  ),
                  icon: Icon(Icons.close, color: cores.acao),
                  onPressed: aoFechar,
                ),
            ],
          ),
          if (aoResponder != null) ...[
            const SizedBox(height: Espacos.xs),
            Wrap(
              spacing: Espacos.xs,
              runSpacing: Espacos.xs,
              children: [
                if (fala.cabe) ...[
                  opcao(tr('Use favorites', 'Usar favoritos'), usar: true),
                  opcao(tr("Don't use", 'Não usar'), usar: false),
                ] else
                  opcao(
                    tr('Plan without favorites', 'Montar sem favoritos'),
                    usar: false,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A pessoa fechou a pergunta, e nada foi montado.
class BalaoCancelado extends StatelessWidget {
  const BalaoCancelado({super.key});

  @override
  Widget build(BuildContext context) => Balao(
    cor: CoresApp.of(context).superficieDestaque,
    child: Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        tr(
          "All right, I didn't plan the itinerary.",
          'Tudo bem, não montei o roteiro.',
        ),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}
