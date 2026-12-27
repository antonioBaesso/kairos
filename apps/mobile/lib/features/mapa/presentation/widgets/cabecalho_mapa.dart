import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

import '../textos.dart';

/// Nome do app, selo de demonstração e o local mostrado no mapa.
class CabecalhoMapa extends StatelessWidget {
  const CabecalhoMapa({
    required this.local,
    this.atualizadoEm,
    this.dadosFicticios = false,
    super.key,
  });

  final String local;

  /// Nulo enquanto não há dados.
  final DateTime? atualizadoEm;
  final bool dadosFicticios;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    // Deitada, a tela é baixa: tudo numa linha deixa mais espaço ao mapa
    final deitada = MediaQuery.orientationOf(context) == Orientation.landscape;
    final marca = Wrap(
      spacing: Espacos.sm,
      runSpacing: Espacos.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          // Já é grande; crescendo mais, tomaria o lugar do mapa
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text('Kairos', style: textos.headlineMedium),
          ),
        ),
        SeloDemonstracao(dadosFicticios: dadosFicticios),
      ],
    );
    final ondeEsta = Row(
      children: [
        Icone(Icones.pin, cor: cores.acao, tamanho: 16),
        const SizedBox(width: Espacos.xxs),
        Expanded(
          child: Wrap(
            spacing: Espacos.xs,
            children: [
              Text(
                local,
                style: secundario?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (atualizadoEm case final hora?)
                Text('Atualizado às ${horaEscrita(hora)}', style: secundario),
            ],
          ),
        ),
      ],
    );
    return ColoredBox(
      color: cores.fundo,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Espacos.md,
            Espacos.xs,
            Espacos.md,
            Espacos.sm,
          ),
          child: deitada
              ? Row(
                  children: [
                    Flexible(child: marca),
                    const SizedBox(width: Espacos.md),
                    Expanded(child: ondeEsta),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    marca,
                    const SizedBox(height: Espacos.xxs),
                    ondeEsta,
                  ],
                ),
        ),
      ),
    );
  }
}
