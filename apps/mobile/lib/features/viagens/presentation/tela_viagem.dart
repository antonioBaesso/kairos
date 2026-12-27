import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minhas_viagens.dart';
import '../domain/viagem.dart';
import 'tela_viagens.dart';
import 'textos_viagem.dart';

/// Leva o mapa ao destino e, se houver [lugar], abre o painel dele.
typedef VerNoMapa = void Function(
  BuildContext context,
  Cidade destino, [
  LugarGuardado? lugar,
]);

class TelaViagem extends StatelessWidget {
  const TelaViagem(this.id, {required this.verNoMapa, super.key});

  final String id;
  final VerNoMapa verNoMapa;

  @override
  Widget build(BuildContext context) => Pagina(
    titulo: 'Viagem',
    acoes: [
      IconButton(
        tooltip: 'Editar viagem',
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => context.push(Caminhos.editarViagem(id)),
      ),
    ],
    child: ComViagens(
      construir: (viagens) {
        final viagem = viagens.firstWhereOrNull((v) => v.id == id);
        return viagem == null
            ? const Aviso(
                icone: Icons.luggage_outlined,
                titulo: 'Viagem não encontrada',
                texto: 'Ela pode ter sido apagada.',
              )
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
        title: const Text('Apagar esta viagem?'),
        content: Text(
          '"${widget.viagem.nome}" e os lugares guardados nela serão apagados '
          'deste aparelho.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Apagar'),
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
    return ListView(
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
          child: const Text('Ver o destino no mapa'),
        ),
        if (_erro case final erro?)
          Padding(
            padding: const EdgeInsets.only(top: Espacos.sm),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Text(erro, style: textos.bodyMedium),
            ),
          ),
        const SizedBox(height: Espacos.lg),
        Wrap(
          spacing: Espacos.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text('Lugares guardados', style: textos.titleLarge),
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
            'Nenhum lugar ainda. No mapa, toque numa bolha e escolha '
            '"Guardar em viagem".',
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
              aoTocar: () =>
                  widget.verNoMapa(context, viagem.destino, guardado),
              fim: IconButton(
                tooltip: 'Tirar ${guardado.ponto.nome} da viagem',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async => _mostrar(
                  await _viagens.tirarLugar(viagem.id, guardado.ponto),
                ),
              ),
            ),
          ),
        const SizedBox(height: Espacos.lg),
        TextButton(onPressed: _apagar, child: const Text('Apagar viagem')),
      ],
    );
  }
}
