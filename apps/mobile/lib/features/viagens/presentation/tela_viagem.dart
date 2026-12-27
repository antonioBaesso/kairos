import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minhas_viagens.dart';
import '../domain/viagem.dart';
import 'tela_viagens.dart';
import 'textos_viagem.dart';

/// Leva o mapa a [centro] e, se houver [lugar], abre o painel dele.
typedef VerNoMapa = void Function(
  BuildContext context,
  Cidade centro, [
  LugarGuardado? lugar,
]);

class TelaViagem extends StatelessWidget {
  const TelaViagem(this.id, {required this.verNoMapa, super.key});

  final String id;
  final VerNoMapa verNoMapa;

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: tr('Trip', 'Viagem'),
    acoes: [
      IconButton(
        tooltip: tr('Edit trip', 'Editar viagem'),
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => context.push(Caminhos.editarViagem(id)),
      ),
    ],
    child: ComViagens(
      construir: (viagens) {
        final viagem = viagens.firstWhereOrNull((v) => v.id == id);
        return viagem == null
            ? const ViagemNaoEncontrada()
            : _Detalhes(viagem, verNoMapa);
      },
    ),
  );
}

class _Detalhes extends ConsumerStatefulWidget {
  const _Detalhes(this.viagem, this.verNoMapa);

  final Viagem viagem;
  final VerNoMapa verNoMapa;

  @override
  ConsumerState<_Detalhes> createState() => _DetalhesState();
}

class _DetalhesState extends ConsumerState<_Detalhes> {
  String? _erro;

  MinhasViagens get _viagens => ref.read(minhasViagensProvider.notifier);

  void _mostrar(Result<void> resultado) {
    if (!mounted) return;
    setState(
      () => _erro = switch (resultado) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  Future<void> _apagar() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete this trip?', 'Apagar esta viagem?')),
        content: Text(
          tr(
            '"${widget.viagem.nome}" and the places saved to it will be deleted from this device.',
            '"${widget.viagem.nome}" e os lugares guardados nela serão apagados '
                'deste aparelho.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete', 'Apagar')),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    final navegador = Navigator.of(context);
    final apagou = await _viagens.apagar(widget.viagem.id);
    if (apagou is Ok) {
      navegador.pop();
    } else {
      _mostrar(apagou);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final viagem = widget.viagem;
    final lista = ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(viagem.nome, style: textos.headlineMedium),
          ),
        ),
        const SizedBox(height: Espacos.xs),
        Text(
          '${viagem.destino.nomeCompleto}\n${periodoEscrito(viagem)}',
          style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
        ),
        const SizedBox(height: Espacos.md),
        FilledButton(
          onPressed: () => widget.verNoMapa(context, viagem.destino),
          child: Text(
            tr('See the destination on the map', 'Ver o destino no mapa'),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: Espacos.lg),
        Wrap(
          spacing: Espacos.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                tr('Saved places', 'Lugares guardados'),
                style: textos.titleLarge,
              ),
            ),
            if (viagem.lugares.isNotEmpty)
              SeloDemonstracao(
                dadosFicticios: viagem.lugares.any((l) => l.ficticio),
              ),
          ],
        ),
        const SizedBox(height: Espacos.xs),
        if (viagem.lugares.isEmpty)
          Text(
            tr(
              'No places yet. On the map, tap a bubble and choose "Save to a trip".',
              'Nenhum lugar ainda. No mapa, toque numa bolha e escolha '
                  '"Guardar em viagem".',
            ),
            style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
          ),
        for (final guardado in viagem.lugares)
          Padding(
            padding: const EdgeInsets.only(bottom: Espacos.xs),
            child: LinhaToque(
              icone: Icones.pin,
              titulo: guardado.ponto.nome,
              detalhe: [
                guardado.ponto.categoria.nome,
                ?guardado.ponto.endereco,
              ].join('\n'),
              aoTocar: () => widget.verNoMapa(
                context,
                viagem.centroPara(guardado),
                guardado,
              ),
              fim: IconButton(
                tooltip: tr(
                  'Remove ${guardado.ponto.nome} from the trip',
                  'Tirar ${guardado.ponto.nome} da viagem',
                ),
                icon: const Icon(Icons.delete_outline),
                onPressed: () async => _mostrar(
                  await _viagens.tirarLugar(viagem.id, guardado.ponto),
                ),
              ),
            ),
          ),
        const SizedBox(height: Espacos.lg),
        TextButton(
          onPressed: _apagar,
          child: Text(tr('Delete trip', 'Apagar viagem')),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: lista),
        RecadoErro(_erro),
      ],
    );
  }
}
