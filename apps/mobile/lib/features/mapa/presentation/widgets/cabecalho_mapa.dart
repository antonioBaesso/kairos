import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

/// Nome do app, selo de demonstração e o local mostrado no mapa.
class CabecalhoMapa extends StatelessWidget {
  const CabecalhoMapa({required this.local, super.key});

  final String local;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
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
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Espacos.sm,
                  runSpacing: Espacos.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Kairos', style: textos.headlineMedium),
                    ),
                    const SeloDemonstracao(),
                  ],
                ),
                const SizedBox(height: Espacos.xxs),
                Row(
                  children: [
                    Icone(Icones.pin, cor: cores.acao, tamanho: 16),
                    const SizedBox(width: Espacos.xxs),
                    Expanded(
                      child: Text(
                        local,
                        style: textos.bodyMedium?.copyWith(
                          color: cores.textoSecundario,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
