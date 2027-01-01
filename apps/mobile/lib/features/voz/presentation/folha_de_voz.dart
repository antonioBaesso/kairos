import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../application/ditado.dart';
import '../domain/servico_de_voz.dart';

/// Explica, ouve e mostra o que foi reconhecido. Fecha sozinha no fim.
class FolhaDeVoz extends ConsumerStatefulWidget {
  const FolhaDeVoz(
    this.uso, {
    required this.aoOuvir,
    required this.aoSair,
    super.key,
  });

  final UsoDaVoz uso;
  final ValueChanged<String> aoOuvir;

  /// Depois da animação: até lá, a captura desta folha ainda existe.
  final VoidCallback aoSair;

  @override
  ConsumerState<FolhaDeVoz> createState() => _FolhaDeVozState();
}

class _FolhaDeVozState extends ConsumerState<FolhaDeVoz> {
  @override
  void dispose() {
    widget.aoSair();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = ditadoProvider(widget.uso);
    final rota = ModalRoute.of(context);
    ref.listen(provider, (_, estado) {
      // Já fechando: outro pop tiraria a tela de baixo
      if (rota == null || !rota.isCurrent) return;
      switch (estado) {
        case DitadoPronto(:final texto):
          widget.aoOuvir(texto);
          Navigator.of(context).pop();
        case DitadoInterrompido():
          Navigator.of(context).pop();
        case _:
      }
    });
    final ditado = ref.read(provider.notifier);
    void fechar() => Navigator.of(context).pop();
    final cancelar = OutlinedButton(
      onPressed: fechar,
      child: Text(tr('Cancel', 'Cancelar')),
    );
    final digitar = TextButton(
      onPressed: fechar,
      child: Text(tr('Keep typing', 'Continuar digitando')),
    );
    List<Widget> ouvindo(String texto, {required bool parando}) => [
      _Ouvindo(texto, parando: parando),
      FilledButton(
        onPressed: parando ? null : ditado.parar,
        child: Text(tr('Stop', 'Parar')),
      ),
      cancelar,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.md,
        Espacos.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Espacos.sm,
        children: switch (ref.watch(provider)) {
          DitadoExplicando() => [
            const _Explicacao(),
            FilledButton(
              onPressed: ditado.continuar,
              child: Text(tr('Continue', 'Continuar')),
            ),
            digitar,
          ],
          DitadoFalhou(:final falha) => [
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                falha.mensagem,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (_semPermissao(falha))
              FilledButton(
                onPressed: ditado.abrirAjustes,
                child: Text(tr('Open settings', 'Abrir ajustes')),
              ),
            OutlinedButton(
              onPressed: ditado.comecar,
              child: Text(tr('Try again', 'Tentar de novo')),
            ),
            digitar,
          ],
          DitadoOuvindo(:final texto, :final parando) => ouvindo(
            texto,
            parando: parando,
          ),
          DitadoPronto(:final texto) => ouvindo(texto, parando: true),
          DitadoPreparando() || DitadoInterrompido() => [
            Text(
              tr('Getting ready…', 'Preparando…'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            cancelar,
          ],
        },
      ),
    );
  }

  static bool _semPermissao(Falha falha) =>
      falha is FalhaVoz && falha.motivo == MotivoSemVoz.semPermissao;
}

class _Explicacao extends StatelessWidget {
  const _Explicacao();

  @override
  Widget build(BuildContext context) => Text(
    tr(
      "Kairos uses the microphone only while you speak, and doesn't keep the audio. Your phone's voice service turns speech into text, and it may send the audio to the company that runs it. Next, the system may ask for your permission.",
      'O Kairos usa o microfone só enquanto você fala, e não guarda o áudio. '
          'Quem transforma a fala em texto é o serviço de voz do seu aparelho, '
          'que pode enviar o áudio à empresa responsável por ele. A seguir, o '
          'sistema pode pedir a sua permissão.',
    ),
    style: Theme.of(context).textTheme.bodyMedium,
  );
}

/// Sem região viva: o leitor de tela falaria por cima da pessoa, e o microfone
/// ouviria.
class _Ouvindo extends StatelessWidget {
  const _Ouvindo(this.texto, {required this.parando});

  final String texto;
  final bool parando;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Espacos.xs,
      children: [
        Row(
          spacing: Espacos.xs,
          children: [
            Icone(Icones.microfone, cor: cores.acao),
            Flexible(
              child: Text(
                parando
                    ? tr('Finishing…', 'Terminando…')
                    : tr('Listening…', 'Ouvindo…'),
                style: textos.titleMedium,
              ),
            ),
          ],
        ),
        Text(
          texto.isEmpty ? tr('Speak now.', 'Pode falar.') : texto,
          style: texto.isEmpty
              ? textos.bodyMedium?.copyWith(color: cores.textoSecundario)
              : textos.bodyLarge,
        ),
      ],
    );
  }
}
