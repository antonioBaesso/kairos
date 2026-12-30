import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/sugestao_do_mapa.dart';

/// Abre o painel de um lugar sobre o mapa. Ligado em `app/`.
final abrirLugarProvider =
    Provider<void Function(BuildContext, PontoInteresse)>(
      (ref) => throw StateError('abrirLugarProvider precisa ser injetado'),
    );

/// Barra ao lado do botão do assistente, com uma sugestão do perfil da pessoa.
/// Sem o que sugerir, convida para a conversa.
class FaixaSugestao extends ConsumerStatefulWidget {
  const FaixaSugestao({super.key});

  @override
  ConsumerState<FaixaSugestao> createState() => _FaixaSugestaoState();
}

class _FaixaSugestaoState extends ConsumerState<FaixaSugestao> {
  bool _conversando = false;

  /// Um toque repetido não abre a conversa duas vezes.
  Future<void> _conversar() async {
    if (_conversando) return;
    _conversando = true;
    await context.push(Caminhos.assistente);
    _conversando = false;
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(sugestaoDoMapaProvider);
    final (titulo, detalhe, lugar) = switch (estado) {
      SugestaoEsperando() => (null, '', null),
      SugestaoSemGostos() => (
        tr('What do you like?', 'Do que você gosta?'),
        tr(
          'Tell me and I will suggest places',
          'Conte, e eu sugiro lugares aqui',
        ),
        null,
      ),
      SugestaoNenhuma() => (
        tr('Nothing your style right now', 'Nada do seu gosto agora'),
        tr('Ask the assistant for more', 'Peça mais ao assistente'),
        null,
      ),
      SugestaoPronta(:final sugestao) => (
        tr(
          'For you: ${sugestao.lugar.nome}',
          'Para você: ${sugestao.lugar.nome}',
        ),
        sugestao.motivo,
        sugestao.lugar,
      ),
    };
    if (titulo == null) return const SizedBox.shrink();
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final temOutra = estado is SugestaoPronta && estado.temOutra;
    return Material(
      color: cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Tamanhos.botaoFlutuante),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                // Ao pedir outra, o leitor de tela diz qual veio
                liveRegion: lugar != null,
                child: InkWell(
                  onTap: () => lugar == null
                      ? _conversar()
                      : ref.read(abrirLugarProvider)(context, lugar),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Tamanhos.botaoFlutuante,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        Espacos.sm,
                        Espacos.xxs,
                        temOutra ? 0 : Espacos.sm,
                        Espacos.xxs,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(titulo, style: textos.titleMedium),
                          Text(
                            detalhe,
                            style: textos.bodyMedium?.copyWith(
                              color: cores.textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (temOutra)
              IconButton(
                tooltip: tr('Another suggestion', 'Outra sugestão'),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(alvoDeToque),
                ),
                icon: Icon(Icons.refresh, color: cores.acao),
                onPressed: ref.read(sugestaoDoMapaProvider.notifier).outra,
              ),
          ],
        ),
      ),
    );
  }
}
