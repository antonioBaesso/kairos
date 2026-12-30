import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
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

  /// Nulo quando está tudo em dia.
  static ({String texto, bool carregando, bool erro})? de(WidgetRef ref) {
    final (lugares, carregando, erro) = switch (ref.watch(
      lugaresNoMapaProvider,
    )) {
      LugaresCarregando() => (null, true, false),
      LugaresProntos(:final dados, :final aviso?) => (
        tr(
          '${aviso.mensagem} Showing places from ${horaEscrita(dados.atualizadoEm)}.',
          '${aviso.mensagem} '
              'Mostrando os lugares das ${horaEscrita(dados.atualizadoEm)}.',
        ),
        false,
        false,
      ),
      LugaresProntos(:final dados) when dados.lugares.isEmpty => (
        tr('No places found around here.', 'Nenhum lugar encontrado por aqui.'),
        false,
        false,
      ),
      LugaresProntos()
          when ref.watch(lugaresSugeridosProvider)?.lugares.isEmpty ?? false =>
        (
          tr(
            'Your settings hide every place around here.',
            'Suas configurações escondem todos os lugares daqui.',
          ),
          false,
          false,
        ),
      LugaresProntos() => (null, false, false),
      LugaresIndisponiveis(:final falha) => (falha.mensagem, false, true),
    };
    final semLocal = switch (ref.watch(localAtualProvider)) {
      LocalPronto(:final falha?) => tr(
        '${falha.mensagem} Showing your last position.',
        '${falha.mensagem} Mostrando sua última posição.',
      ),
      _ => null,
    };
    final texto = [?semLocal, ?lugares].join('\n');
    return texto.isEmpty && !carregando
        ? null
        : (texto: texto, carregando: carregando, erro: erro);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recado = de(ref);
    if (recado == null) return const SizedBox.shrink();
    final (:texto, :carregando, :erro) = recado;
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
              if (texto.isNotEmpty)
                Text(texto, style: Theme.of(context).textTheme.bodyMedium),
              if (carregando) const _Buscando(),
              if (erro)
                TextButton(
                  onPressed: ref
                      .read(lugaresNoMapaProvider.notifier)
                      .tentarDeNovo,
                  child: Text(tr('Try again', 'Tentar de novo')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explica a demora quando o servidor estava dormindo.
class _Buscando extends StatefulWidget {
  const _Buscando();

  @override
  State<_Buscando> createState() => _BuscandoState();
}

class _BuscandoState extends State<_Buscando> {
  bool _demorou = false;
  late final Timer _relogio;

  @override
  void initState() {
    super.initState();
    _relogio = Timer(
      const Duration(seconds: 8),
      () => setState(() => _demorou = true),
    );
  }

  @override
  void dispose() {
    _relogio.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    _demorou
        ? tr(
            'Waking up the server… It can take a minute.',
            'Acordando o servidor… Pode levar um minuto.',
          )
        : tr('Finding places…', 'Buscando lugares…'),
    style: Theme.of(context).textTheme.bodyMedium,
  );
}
