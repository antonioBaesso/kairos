import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/atalho.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/core/widgets/teclado.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import 'campo_pergunta.dart';
import 'escolhas_roteiro.dart';
import 'fala_favoritos.dart';
import 'fala_plano.dart';
import 'fala_roteiro.dart';
import 'fala_surpresa.dart';
import 'falas.dart';
import 'transporte_na_cidade.dart';

/// Conversa que sugere o que fazer por perto.
class TelaAssistente extends ConsumerStatefulWidget {
  const TelaAssistente({super.key});

  @override
  ConsumerState<TelaAssistente> createState() => _TelaAssistenteState();
}

class _TelaAssistenteState extends ConsumerState<TelaAssistente> {
  final _ultima = GlobalKey();
  double _teclado = 0;
  Size? _tela;
  String? _erro;

  Future<void> _limpar() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(tr('Clear this chat?', 'Limpar esta conversa?')),
        content: Text(
          tr(
            'This deletes the messages and what you said in this chat: tastes, refusals and itinerary choices. What was already in the memory stays, and so does how you get around.',
            'Isto apaga as mensagens e o que você disse nesta conversa: '
                'gostos, recusas e escolhas do roteiro. O que já estava na '
                'memória fica, e o meio de transporte também.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Clear', 'Limpar')),
          ),
        ],
      ),
    );
    if (!mounted || !(confirmou ?? false)) return;
    final limpou = await ref.read(conversaProvider.notifier).limpar();
    if (!mounted) return;
    setState(
      () => _erro = switch (limpou) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Abrir o teclado ou girar o aparelho pode esconder a última fala
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final tela = MediaQuery.sizeOf(context);
    if (teclado > _teclado || tela != _tela) _mostrarUltima(animar: false);
    _teclado = teclado;
    _tela = tela;
  }

  /// Leva ao começo da última fala; se ela couber, aparece inteira.
  void _mostrarUltima({bool animar = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final fala = _ultima.currentContext;
        if (fala == null || !fala.mounted) return;
        Scrollable.ensureVisible(
          fala,
          duration: animar && !MediaQuery.disableAnimationsOf(fala)
              ? const Duration(milliseconds: 250)
              : Duration.zero,
        );
      });

  @override
  Widget build(BuildContext context) {
    ref.listen(conversaProvider, (_, _) => _mostrarUltima());
    final adultos = ref.watch(adultosLigadosProvider);
    final (:falas, :pensando) = ref.watch(
      conversaProvider.select((e) => (falas: e.falas, pensando: e.pensando)),
    );
    final conversa = ref.read(conversaProvider.notifier);
    final itens = <Widget>[
      if (falas.isEmpty) ...[
        if (cidadeSemTransporte(ref) case final cidade?)
          PerguntaDoTransporte(cidade, key: ValueKey(cidade)),
        const _Apresentacao(),
        LinhaToque(
          icone: Icones.relogio,
          titulo: tr('Plan an itinerary', 'Montar roteiro'),
          detalhe: tr(
            'Choose the time, the places and the pace',
            'Escolha o tempo, os lugares e o ritmo',
          ),
          aoTocar: () => abrirEscolhasDoRoteiro(context),
        ),
        _Exemplos(conversa.perguntar),
      ],
      for (final (i, fala) in falas.indexed)
        switch (fala) {
          FalaDaPessoa(:final texto) => BalaoDaPessoa(texto),
          // A pessoa pode ter desligado os adultos depois da resposta
          _ when !adultos && lugaresDe(fala).any((l) => l.adulto) =>
            const BalaoEscondido(),
          FalaDoAssistente(:final resposta, :final lembrados) =>
            BalaoDaResposta(resposta, lembrados: lembrados),
          FalaDoRoteiro(:final paradas, :final pedido, :final favoritos) =>
            BalaoDoRoteiro(paradas, pedido: pedido, favoritos: favoritos),
          final FalaDosFavoritos f => BalaoDosFavoritos(
            f,
            aoResponder: i == falas.length - 1
                ? (usar) => conversa.responderFavoritos(usar: usar)
                : null,
            aoFechar: i == falas.length - 1 ? conversa.cancelarRoteiro : null,
          ),
          FalaCancelada() => const BalaoCancelado(),
          FalaDaSurpresa(:final surpresa) => BalaoDaSurpresa(
            surpresa,
            aoPedirOutra: i == falas.length - 1 ? conversa.surpreender : null,
          ),
          FalaSemSurpresa(:final pedido) => BalaoSemSurpresa(
            pedido,
            aoTentar: i == falas.length - 1 ? conversa.surpreender : null,
          ),
          FalaDoPlano(:final plano) => BalaoDoPlano(
            plano,
            aoEscolher: i == falas.length - 1 ? conversa.perguntar : null,
          ),
          FalaComFalha(:final falha) => BalaoDaFalha(
            falha.mensagem,
            aoTentar: i == falas.length - 1 ? conversa.tentarDeNovo : null,
          ),
        },
      if (pensando) const FalaPensando(),
    ];
    // Lido aqui: dentro da página, o teclado já foi descontado
    final baixo = poucaAlturaAcimaDoTeclado(context);
    final escala = MediaQuery.textScalerOf(context).scale(16) / 16;
    final apertado = poucaAltura(context, minima: 360 * math.max(1, escala));
    return Pagina(
      titulo: tr('Assistant', 'Assistente'),
      acoes: [
        // No começo, a linha grande já faz isso
        if (falas.isNotEmpty) ...[
          IconButton(
            tooltip: tr('Clear chat', 'Limpar conversa'),
            style: IconButton.styleFrom(
              foregroundColor: CoresApp.of(context).acao,
              minimumSize: const Size.square(alvoDeToque),
            ),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: pensando ? null : _limpar,
          ),
          IconButton(
            tooltip: tr('Plan an itinerary', 'Montar roteiro'),
            style: IconButton.styleFrom(
              minimumSize: const Size.square(alvoDeToque),
            ),
            icon: Icone(Icones.relogio, cor: CoresApp.of(context).acao),
            onPressed: pensando ? null : () => abrirEscolhasDoRoteiro(context),
          ),
        ],
      ],
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(Espacos.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Espacos.sm,
                children: [
                  for (final (i, item) in itens.indexed)
                    KeyedSubtree(
                      key: falas.isNotEmpty && i == itens.length - 1
                          ? _ultima
                          : null,
                      child: item,
                    ),
                ],
              ),
            ),
          ),
          RecadoErro(_erro),
          if (!apertado)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Espacos.md,
                Espacos.xs,
                Espacos.md,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Atalho(
                  icone: (cor) => Icone(
                    Icones.bolhas,
                    cor: cor,
                    tamanho: Tamanhos.iconePequeno,
                  ),
                  texto: tr('Surprise me', 'Me surpreenda'),
                  aoTocar: pensando ? null : conversa.surpreender,
                ),
              ),
            ),
          CampoPergunta(
            aoEnviar: conversa.perguntar,
            livre: !pensando,
            baixo: baixo,
            antes: apertado
                ? IconButton(
                    tooltip: tr('Surprise me', 'Me surpreenda'),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(alvoDeToque),
                    ),
                    icon: Icone(Icones.bolhas, cor: CoresApp.of(context).acao),
                    onPressed: pensando ? null : conversa.surpreender,
                  )
                : null,
          ),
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
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: cores.selo,
                    borderRadius: BorderRadius.circular(Cantos.etiqueta),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(Espacos.xs),
                    child: Icone(
                      Icones.bolhas,
                      cor: cores.sobreSelo,
                      tamanho: 26,
                    ),
                  ),
                ),
                Semantics(
                  container: true,
                  header: true,
                  child: Text(
                    tr('What are you up for?', 'Bora fazer o quê?'),
                    style: textos.titleLarge,
                  ),
                ),
                SeloDemonstracao(dadosFicticios: mapa.demonstracao),
              ],
            ),
            const SizedBox(height: Espacos.xs),
            Text(
              tr(
                'Suggestions ${switch (mapa.cidade) {
                  null => 'near you',
                  final cidade => 'for $cidade',
                }}, only with places that are on the map.',
                'Sugestões ${switch (mapa.cidade) {
                  null => 'para perto de você',
                  final cidade => 'para $cidade',
                }}, só com lugares que estão no mapa.',
              ),
              style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
            ),
            if (!mapa.demonstracao) ...[
              const SizedBox(height: Espacos.xs),
              Text(
                tr(
                  'What you write and what the assistant remembers about you go to Groq, the artificial intelligence company, in the United States. Your location is not sent to it. Your favorites go only to the Kairos server, to plan the itinerary, and are not stored there.',
                  'O que você escrever e o que o assistente lembra de você vão '
                      'para a Groq, a empresa da inteligência artificial, nos '
                      'Estados Unidos. Sua localização não vai para ela. Seus '
                      'favoritos vão só ao servidor do Kairos, para montar o '
                      'roteiro, e não ficam guardados lá.',
                ),
                style: textos.bodyMedium?.copyWith(
                  color: cores.textoSecundario,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Exemplos extends StatelessWidget {
  const _Exemplos(this.aoEscolher);

  final ValueChanged<String> aoEscolher;

  static List<String> get _perguntas => [
    tr(
      'I want to do something different today',
      'Hoje quero fazer algo diferente',
    ),
    tr('What can I do tonight?', 'O que fazer hoje à noite?'),
    tr('Is there a cinema nearby?', 'Tem cinema por perto?'),
    tr('Where can I eat now?', 'Onde comer agora?'),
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
            tr('Try asking', 'Experimente perguntar'),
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
                side: BorderSide(color: cores.acao),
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
