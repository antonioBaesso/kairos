import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';
import '../../application/lugares_no_mapa.dart';
import '../../application/lugares_visiveis.dart';
import '../textos.dart';

/// Carregando, vazio, erro, sem conexão ou sem localização, sem esconder o
/// mapa. Some quando está tudo em dia.
class RecadoLugares extends ConsumerWidget {
  const RecadoLugares({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (lugares, carregando, erro) = switch (ref.watch(
      lugaresNoMapaProvider,
    )) {
      LugaresCarregando() => ('Buscando lugares…', true, false),
      LugaresProntos(:final dados, :final aviso?) => (
        '${aviso.mensagem} '
            'Mostrando os lugares das ${horaEscrita(dados.atualizadoEm)}.',
        false,
        false,
      ),
      LugaresProntos(:final dados) when dados.lugares.isEmpty => (
        'Nenhum lugar encontrado por aqui.',
        false,
        false,
      ),
      LugaresProntos()
          when ref.watch(lugaresSugeridosProvider)?.lugares.isEmpty ?? false =>
        ('Suas configurações escondem todos os lugares daqui.', false, false),
      LugaresProntos() => (null, false, false),
      LugaresIndisponiveis(:final falha) => (falha.mensagem, false, true),
    };
    final semLocal = switch (ref.watch(localAtualProvider)) {
      LocalPronto(:final falha?) =>
        '${falha.mensagem} Mostrando sua última posição.',
      _ => null,
    };
    final texto = [?semLocal, ?lugares].join('\n');
    if (texto.isEmpty) return const SizedBox.shrink();
    final cores = CoresApp.of(context);
    return Semantics(
      liveRegion: true,
      child: Material(
        color: cores.superficie,
        borderRadius: BorderRadius.circular(Cantos.campo),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Espacos.md,
            vertical: Espacos.sm,
          ),
          child: Wrap(
            spacing: Espacos.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (carregando)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              Text(texto, style: Theme.of(context).textTheme.bodyMedium),
              if (erro)
                TextButton(
                  onPressed: ref
                      .read(lugaresNoMapaProvider.notifier)
                      .tentarDeNovo,
                  child: const Text('Tentar de novo'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
