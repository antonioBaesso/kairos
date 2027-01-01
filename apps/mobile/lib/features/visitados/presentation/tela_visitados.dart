import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_visitados.dart';
import '../domain/visita.dart';
import 'botao_ja_fui.dart';

/// Os lugares a que a pessoa já foi, que abrem mesmo sem conexão.
class TelaVisitados extends ConsumerStatefulWidget {
  const TelaVisitados({
    required this.miniatura,
    required this.abrir,
    super.key,
  });

  final Widget Function(PontoInteresse lugar) miniatura;

  /// Mostra os detalhes do lugar.
  final void Function(BuildContext context, Visita visita) abrir;

  @override
  ConsumerState<TelaVisitados> createState() => _TelaVisitadosState();
}

class _TelaVisitadosState extends ConsumerState<TelaVisitados> {
  String? _erro;

  MeusVisitados get _visitados => ref.read(meusVisitadosProvider.notifier);

  Future<void> _fazer(Future<Result<void>> mudanca) async {
    final resultado = await mudanca;
    if (!mounted) return;
    setState(
      () => _erro = switch (resultado) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  Future<void> _apagarTudo() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(tr('Clear the history?', 'Apagar o histórico?')),
        content: Text(
          tr(
            'All visited places will be deleted from this device, including any that are hidden by your settings.',
            'Todos os lugares visitados serão apagados deste aparelho, '
                'inclusive os que suas configurações escondem.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Clear', 'Apagar')),
          ),
        ],
      ),
    );
    if (mounted && (confirmou ?? false)) {
      await _fazer(_visitados.apagarTudo());
    }
  }

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Visited places', 'Lugares visitados'),
    child: switch (ref.watch(meusVisitadosProvider)) {
      VisitadosCarregando() => Center(
        child: CircularProgressIndicator(
          semanticsLabel: tr(
            'Opening your visited places',
            'Abrindo seus lugares visitados',
          ),
        ),
      ),
      VisitadosIndisponiveis(:final falha) => Aviso(
        anunciar: true,
        icone: Icons.error_outline,
        titulo: tr('Something went wrong', 'Algo deu errado'),
        texto: falha.mensagem,
        acao: FilledButton(
          onPressed: _visitados.tentarDeNovo,
          child: Text(tr('Try again', 'Tentar de novo')),
        ),
      ),
      VisitadosProntos() => _prontos(
        ref.watch(visitasVisiveisProvider) ?? const [],
      ),
    },
  );

  Widget _prontos(List<Visita> visitas) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: visitas.isEmpty
            ? Aviso(
                icone: Icons.check_circle_outline,
                titulo: tr(
                  'No visited places yet',
                  'Nenhum lugar visitado ainda',
                ),
                texto: tr(
                  'Open a place and tap "I\'ve been here". The history is stored only on this device, and these places are left out of "Surprise me".',
                  'Abra um lugar e toque em "Já fui aqui". O histórico fica só '
                      'neste aparelho, e esses lugares não entram no "Me '
                      'surpreenda".',
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(Espacos.md),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SeloDemonstracao(
                      dadosFicticios: visitas.any((v) => v.ficticio),
                    ),
                  ),
                  for (final v in visitas)
                    Padding(
                      key: ValueKey(v.chave),
                      padding: const EdgeInsets.only(top: Espacos.xs),
                      child: _Item(
                        v,
                        miniatura: widget.miniatura(v.ponto),
                        aoAbrir: () => widget.abrir(context, v),
                        aoTirar: () => _fazer(_visitados.tirar(v.chave)),
                      ),
                    ),
                  const SizedBox(height: Espacos.sm),
                  Align(
                    child: TextButton(
                      onPressed: _apagarTudo,
                      child: Text(tr('Clear history', 'Apagar histórico')),
                    ),
                  ),
                ],
              ),
      ),
      RecadoErro(_erro),
    ],
  );
}

class _Item extends StatelessWidget {
  const _Item(
    this.visita, {
    required this.miniatura,
    required this.aoAbrir,
    required this.aoTirar,
  });

  final Visita visita;
  final Widget miniatura;
  final VoidCallback aoAbrir;
  final VoidCallback aoTirar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final lugar = visita.ponto;
    return Material(
      color: cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            minTileHeight: Tamanhos.linhaDeLugar,
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(Cantos.etiqueta),
              child: SizedBox.square(
                dimension: Tamanhos.miniatura,
                child: miniatura,
              ),
            ),
            title: Text(lugar.nome, style: textos.titleMedium),
            subtitle: Text(
              [
                '${lugar.categoria.nome} · ${marcadoEm(visita)}',
                ?lugar.endereco,
              ].join('\n'),
              style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
            ),
            onTap: aoAbrir,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Espacos.xs),
            child: TextButton(
              onPressed: aoTirar,
              child: Text(
                tr('Remove', 'Remover'),
                semanticsLabel: tr(
                  'Remove ${lugar.nome} from visited places',
                  'Remover ${lugar.nome} dos lugares visitados',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
