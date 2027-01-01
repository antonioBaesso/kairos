import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../domain/assistente.dart';
import '../domain/roteiro_sugerido.dart';

/// Linha com foto e dados do lugar que abre o painel dele. Ligada em `app/`.
final itemDoLugarProvider = Provider<Widget Function(PontoInteresse)>(
  (ref) => throw StateError('itemDoLugarProvider precisa ser injetado'),
);

/// O que outra funcionalidade faz com um roteiro da conversa. Ligado em `app/`.
final acaoDoRoteiroProvider = Provider<Widget Function(RoteiroSugerido)?>(
  (ref) => null,
);

class BalaoDaPessoa extends StatelessWidget {
  const BalaoDaPessoa(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: Espacos.xl),
      child: Align(
        alignment: Alignment.centerRight,
        child: Balao(
          cor: cores.acao,
          child: Text(
            texto,
            semanticsLabel: tr('You: $texto', 'Você: $texto'),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: cores.sobreAcao),
          ),
        ),
      ),
    );
  }
}

class BalaoDaResposta extends ConsumerWidget {
  const BalaoDaResposta(this.resposta, {this.lembrados = const [], super.key});

  final Resposta resposta;
  final List<String> lembrados;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final item = ref.watch(itemDoLugarProvider);
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    return Balao(
      cor: cores.superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ref.watch(noMapaProvider.select((m) => m.demonstracao))) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: SeloDemonstracao(dadosFicticios: true),
            ),
            const SizedBox(height: Espacos.xs),
          ],
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(resposta.texto, style: textos.bodyMedium),
          ),
          for (final s in resposta.sugestoes) ...[
            const SizedBox(height: Espacos.sm),
            // Lido logo antes do lugar, e não junto com os outros motivos
            Semantics(
              container: true,
              child: Text(s.motivo, style: secundario),
            ),
            const SizedBox(height: Espacos.xxs),
            item(s.lugar),
          ],
          if (lembrados.isNotEmpty) ...[
            const SizedBox(height: Espacos.sm),
            VouLembrar(lembrados),
          ],
          const SizedBox(height: Espacos.xs),
          Semantics(
            container: true,
            child: Text(
              resposta.basica
                  ? tr(
                      "Basic mode: the app's own rules, no artificial intelligence.",
                      'Modo básico: por regras do app, sem inteligência artificial.',
                    )
                  : tr(
                      'Made by artificial intelligence. Double-check before you go.',
                      'Feito por inteligência artificial. Confira antes de ir.',
                    ),
              style: secundario,
            ),
          ),
        ],
      ),
    );
  }
}

class BalaoDaFalha extends StatelessWidget {
  const BalaoDaFalha(this.mensagem, {this.aoTentar, super.key});

  final String mensagem;

  /// Nulo quando já houve outra pergunta depois desta.
  final VoidCallback? aoTentar;

  @override
  Widget build(BuildContext context) => Balao(
    cor: CoresApp.of(context).superficieDestaque,
    child: Wrap(
      spacing: Espacos.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          child: Text(mensagem, style: Theme.of(context).textTheme.bodyMedium),
        ),
        if (aoTentar case final tentar?)
          TextButton(
            onPressed: tentar,
            child: Text(tr('Try again', 'Tentar de novo')),
          ),
      ],
    ),
  );
}

class FalaPensando extends StatelessWidget {
  const FalaPensando({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Balao(
        cor: cores.superficieDestaque,
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icone(Icones.bolhas, cor: cores.acao),
              const SizedBox(width: Espacos.xs),
              Flexible(
                child: Text(
                  tr('Typing…', 'Digitando…'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fundo arredondado de cada fala.
class Balao extends StatelessWidget {
  const Balao({required this.cor, required this.child, super.key});

  final Color cor;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: cor,
    borderRadius: BorderRadius.circular(Cantos.campo),
    child: Padding(padding: const EdgeInsets.all(Espacos.sm), child: child),
  );
}

/// Conta à pessoa o que o app acabou de guardar sobre ela.
class VouLembrar extends StatelessWidget {
  const VouLembrar(this.gostos, {super.key});

  final List<String> gostos;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: Text(
      tr(
        'I\'ll remember: ${gostos.join('; ')}. You can delete this in Settings.',
        'Vou lembrar: ${gostos.join('; ')}. '
            'Dá para apagar nas Configurações.',
      ),
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: CoresApp.of(context).textoSecundario),
    ),
  );
}

/// No lugar de uma resposta com um lugar que a pessoa escolheu não ver mais.
class BalaoEscondido extends StatelessWidget {
  const BalaoEscondido({super.key});

  @override
  Widget build(BuildContext context) => Balao(
    cor: CoresApp.of(context).superficieDestaque,
    child: Text(
      tr(
        'This answer has a place you chose to hide.',
        'Esta resposta tem um lugar que você escolheu esconder.',
      ),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}
