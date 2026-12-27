import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import 'campo_pergunta.dart';
import 'falas.dart';

/// Conversa que sugere o que fazer por perto.
class TelaAssistente extends ConsumerWidget {
  const TelaAssistente({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:falas, :pensando) = ref.watch(
      conversaProvider.select((e) => (falas: e.falas, pensando: e.pensando)),
    );
    final conversa = ref.read(conversaProvider.notifier);
    final comecou = falas.isNotEmpty;
    // De baixo para cima, para a última fala ficar sempre à vista
    final itens = <Widget>[
      if (!comecou) ...[const _Apresentacao(), _Exemplos(conversa.perguntar)],
      if (pensando) const FalaPensando(),
      for (final (i, fala) in falas.reversed.indexed)
        switch (fala) {
          FalaDaPessoa(:final texto) => BalaoDaPessoa(texto),
          FalaDoAssistente(:final resposta) => BalaoDaResposta(resposta),
          FalaComFalha(:final falha) => BalaoDaFalha(
            falha.mensagem,
            aoTentar: i == 0 ? conversa.tentarDeNovo : null,
          ),
        },
    ];
    return Pagina(
      titulo: 'Assistente',
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ListView.separated(
                // Outra lista ao começar, para não herdar a rolagem
                key: ValueKey(comecou),
                reverse: comecou,
                shrinkWrap: true,
                padding: const EdgeInsets.all(Espacos.md),
                itemCount: itens.length,
                separatorBuilder: (_, _) => const SizedBox(height: Espacos.sm),
                itemBuilder: (_, i) => itens[i],
              ),
            ),
          ),
          CampoPergunta(aoEnviar: conversa.perguntar, livre: !pensando),
        ],
      ),
    );
  }
}

class _Apresentacao extends ConsumerWidget {
  const _Apresentacao();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final mapa = ref.watch(noMapaProvider);
    return Material(
      color: cores.superficieDestaque,
      borderRadius: BorderRadius.circular(Cantos.painel),
      child: Padding(
        padding: const EdgeInsets.all(Espacos.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: Espacos.sm,
              runSpacing: Espacos.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icone(Icones.brilho, cor: cores.acao, tamanho: 24),
                Semantics(
                  container: true,
                  header: true,
                  child: Text('Bora fazer o quê?', style: textos.titleLarge),
                ),
                SeloDemonstracao(dadosFicticios: mapa.demonstracao),
              ],
            ),
            const SizedBox(height: Espacos.xs),
            Text(
              'Sugestões ${switch (mapa.cidade) {
                null => 'para perto de você',
                final cidade => 'para $cidade',
              }}, só com lugares que estão no mapa.',
              style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }
}

class _Exemplos extends StatelessWidget {
  const _Exemplos(this.aoEscolher);

  final ValueChanged<String> aoEscolher;

  static const _perguntas = [
    'O que fazer hoje à noite?',
    'Tem cinema por perto?',
    'Onde comer agora?',
  ];

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(
            'Experimente perguntar',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: Espacos.xs),
        for (final p in _perguntas)
          Padding(
            padding: const EdgeInsets.only(bottom: Espacos.xs),
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: cores.superficie,
                foregroundColor: cores.acao,
                minimumSize: const Size.square(alvoDeToque),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Cantos.campo),
                ),
              ),
              onPressed: () => aoEscolher(p),
              child: Text(p),
            ),
          ),
      ],
    );
  }
}
