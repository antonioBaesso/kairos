import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/medida.dart';
import 'package:material_ui/material_ui.dart';

import '../application/local_atual.dart';
import '../application/lugares_no_mapa.dart';
import '../domain/cidade.dart';
import '../domain/coordenada.dart';
import 'bolhas/camada_bolhas.dart';
import 'painel/lista_lugares.dart';
import 'painel/painel_lugar.dart';
import 'widgets/cabecalho_mapa.dart';
import 'widgets/mapa_base.dart';
import 'widgets/recado_lugares.dart';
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
        LocalPronto(:final centro, :final cidade, :final falha) => _Mapa(
          centro: centro,
          cidade: cidade,
          emDia: falha == null,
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

class _Mapa extends ConsumerStatefulWidget {
  const _Mapa({
    required this.centro,
    required this.cidade,
    required this.emDia,
  });

  final Coordenada centro;
  final Cidade? cidade;

  /// Falso quando [centro] é a última posição conhecida, não a atual.
  final bool emDia;

  @override
  ConsumerState<_Mapa> createState() => _MapaState();
}

class _MapaState extends ConsumerState<_Mapa> {
  double _alturaCabecalho = 0;
  double _alturaCreditos = 0;
  double _alturaRecado = 0;

  @override
  Widget build(BuildContext context) {
    final dados = switch (ref.watch(lugaresNoMapaProvider)) {
      LugaresProntos(:final dados) => dados,
      _ => null,
    };
    final margens = EdgeInsets.only(
      top: _alturaCabecalho,
      bottom: MediaQuery.paddingOf(context).bottom,
    );
    return Stack(
      children: [
        Positioned.fill(
          child: MapaBase(
            centro: widget.centro,
            rotuloCentro: widget.cidade?.nome ?? 'Você',
            margens: margens,
            aoMedirCreditos: (altura) =>
                setState(() => _alturaCreditos = altura),
            creditos: dados?.atribuicoes ?? const [],
            camadas: [
              if (dados != null)
                CamadaBolhas(
                  lugares: dados.lugares,
                  centro: widget.centro,
                  agora: ref.watch(agoraProvider),
                  aoTocar: (lugar) => abrirPainel(context, lugar),
                  aoTocarGrupo: (lugares) => abrirLista(context, lugares),
                  // O crédito do mapa e o recado ficam embaixo das bolhas
                  margens:
                      margens +
                      EdgeInsets.only(
                        bottom:
                            _alturaCreditos +
                            Espacos.xs +
                            (_alturaRecado > 0
                                ? _alturaRecado + Espacos.xs
                                : 0),
                      ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaCabecalho = altura),
            child: CabecalhoMapa(
              local:
                  widget.cidade?.nomeCompleto ??
                  (widget.emDia ? 'Perto de você' : 'Sua última posição'),
              atualizadoEm: dados?.atualizadoEm,
              dadosFicticios: dados?.demonstracao ?? false,
            ),
          ),
        ),
        Positioned(
          left: Espacos.md,
          right: Espacos.md,
          bottom: margens.bottom + _alturaCreditos + Espacos.md,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaRecado = altura),
            child: const Center(heightFactor: 1, child: RecadoLugares()),
          ),
        ),
      ],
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
