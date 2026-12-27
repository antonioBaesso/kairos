import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../application/local_atual.dart';
import 'widgets/cabecalho_mapa.dart';
import 'widgets/mapa_base.dart';
import 'widgets/sem_localizacao.dart';

/// Tela inicial: o mapa em volta da pessoa ou da cidade escolhida.
class TelaMapa extends ConsumerStatefulWidget {
  const TelaMapa({super.key});

  @override
  ConsumerState<TelaMapa> createState() => _TelaMapaState();
}

class _TelaMapaState extends ConsumerState<TelaMapa> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(
      onResume: ref.read(localAtualProvider.notifier).conferirAjustes,
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(localAtualProvider);
    return Scaffold(
      body: switch (estado) {
        LocalPronto(:final centro, :final cidade) => Stack(
          children: [
            Positioned.fill(
              child: MapaBase(
                centro: centro,
                rotuloCentro: cidade?.nome ?? 'Você',
                margemInferior: MediaQuery.paddingOf(context).bottom,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: CabecalhoMapa(
                local: cidade?.nomeCompleto ?? 'Perto de você',
              ),
            ),
          ],
        ),
        LocalProcurando() => _ComCabecalho(
          local: 'Procurando sua localização…',
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    semanticsLabel: 'Procurando sua localização',
                  ),
                  const SizedBox(height: Espacos.lg),
                  TextButton(
                    onPressed: ref
                        .read(localAtualProvider.notifier)
                        .preferirCidade,
                    child: const Text('Escolher uma cidade'),
                  ),
                ],
              ),
            ),
          ),
        ),
        LocalExplicarPermissao() => const _ComCabecalho(
          local: 'Sem localização',
          child: ExplicacaoPermissao(),
        ),
        LocalEscolherCidade(:final falha) => _ComCabecalho(
          local: 'Sem localização',
          child: SemLocalizacao(falha: falha),
        ),
      },
    );
  }
}

class _ComCabecalho extends StatelessWidget {
  const _ComCabecalho({required this.local, required this.child});

  final String local;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CabecalhoMapa(local: local),
      Expanded(child: SafeArea(top: false, child: child)),
    ],
  );
}
