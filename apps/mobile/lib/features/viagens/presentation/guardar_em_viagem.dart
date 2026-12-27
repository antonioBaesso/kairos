import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minhas_viagens.dart';
import '../domain/viagem.dart';
import 'textos_viagem.dart';

/// Botão do painel do lugar.
class BotaoGuardarEmViagem extends ConsumerWidget {
  const BotaoGuardarEmViagem(this.lugar, {required this.ficticio, super.key});

  final PontoInteresse lugar;
  final bool ficticio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guardado = switch (ref.watch(minhasViagensProvider)) {
      ViagensProntas(:final viagens) => viagens.any((v) => v.tem(lugar)),
      _ => false,
    };
    return TextButton.icon(
      icon: Icon(guardado ? Icons.bookmark : Icons.bookmark_border),
      label: Text(
        guardado
            ? tr('Saved to a trip', 'Guardado em viagem')
            : tr('Save to a trip', 'Guardar em viagem'),
      ),
      onPressed: () => abrirFolha(
        context,
        nome: tr('Save to a trip', 'Guardar em viagem'),
        mostrarNome: true,
        child: _Viagens((ponto: lugar, ficticio: ficticio)),
      ),
    );
  }
}

class _Viagens extends ConsumerStatefulWidget {
  const _Viagens(this.lugar);

  final LugarGuardado lugar;

  @override
  ConsumerState<_Viagens> createState() => _ViagensState();
}

class _ViagensState extends ConsumerState<_Viagens> {
  String? _erro;

  MinhasViagens get _viagens => ref.read(minhasViagensProvider.notifier);

  Future<void> _marcar(String id, bool guardar) async {
    final resultado = guardar
        ? await _viagens.guardarLugar(id, widget.lugar)
        : await _viagens.tirarLugar(id, widget.lugar.ponto);
    if (!mounted) return;
    setState(
      () => _erro = switch (resultado) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(minhasViagensProvider);
    final textos = Theme.of(context).textTheme;
    final lista = ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.md,
        Espacos.md,
      ),
      children: [
        ...switch (estado) {
          ViagensCarregando() => [
            Center(
              child: CircularProgressIndicator(
                semanticsLabel: tr(
                  'Opening your trips',
                  'Abrindo suas viagens',
                ),
              ),
            ),
          ],
          ViagensIndisponiveis(:final falha) => [
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(falha.mensagem, style: textos.bodyMedium),
            ),
            TextButton(
              onPressed: _viagens.tentarDeNovo,
              child: Text(tr('Try again', 'Tentar de novo')),
            ),
          ],
          ViagensProntas(viagens: []) => [
            Text(
              tr(
                "You haven't created any trips yet.",
                'Você ainda não criou viagens.',
              ),
              style: textos.bodyMedium,
            ),
          ],
          ViagensProntas(:final viagens) => [
            for (final v in viagens) _Opcao(v, widget.lugar.ponto, _marcar),
          ],
        },
        if (estado is ViagensProntas) ...[
          const SizedBox(height: Espacos.sm),
          FilledButton(
            onPressed: () async {
              final id = await context.push<String>(Caminhos.novaViagem);
              if (id != null) await _marcar(id, true);
            },
            child: Text(tr('New trip', 'Nova viagem')),
          ),
        ],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(child: lista),
        RecadoErro(_erro),
      ],
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao(this.viagem, this.lugar, this.aoMarcar);

  final Viagem viagem;
  final PontoInteresse lugar;
  final Future<void> Function(String id, bool guardar) aoMarcar;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(viagem.nome, style: Theme.of(context).textTheme.titleMedium),
    subtitle: Text(
      '${viagem.destino.nomeCompleto} · ${periodoEscrito(viagem)}',
    ),
    value: viagem.tem(lugar),
    onChanged: (marcado) => aoMarcar(viagem.id, marcado ?? false),
  );
}
