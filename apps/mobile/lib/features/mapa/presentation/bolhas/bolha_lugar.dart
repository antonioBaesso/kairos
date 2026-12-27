import 'dart:math';

import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ponto_interesse.dart';
import '../widgets/foto_lugar.dart';
import 'aparencia_categoria.dart';

/// Disco da bolha: foto, película de sabão e ícone da categoria.
class BolhaLugar extends StatelessWidget {
  const BolhaLugar(this.lugar, {super.key});

  final PontoInteresse lugar;

  static const _aro = 4.0;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: cores.pelicula),
      child: Padding(
        padding: const EdgeInsets.all(_aro),
        child: LayoutBuilder(
          builder: (context, limites) => CustomPaint(
            foregroundPainter: PeliculaBolha(
              reflexo: cores.pelicula,
              arcoIris: [
                cores.balada,
                cores.turismo,
                cores.cinema,
                cores.bar,
                cores.balada,
              ],
            ),
            child: Stack(
              alignment: Alignment.bottomCenter,
              fit: StackFit.expand,
              children: [
                ClipOval(
                  child: FotoLugar(
                    lugar,
                    tamanhoIcone: limites.maxWidth * 0.36,
                  ),
                ),
                // Sem foto, o ícone já aparece grande no meio
                if (lugar.foto != null)
                  Align(
                    alignment: const Alignment(0, 0.86),
                    child: _SeloCategoria(lugar.categoria),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SeloCategoria extends StatelessWidget {
  const _SeloCategoria(this.categoria);

  final Categoria categoria;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: categoria.cor(cores),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icone(categoria.icone, cor: cores.sobreCategoria, tamanho: 12),
      ),
    );
  }
}

/// Reflexo claro no alto à esquerda e borda iridescente fina.
final class PeliculaBolha extends CustomPainter {
  const PeliculaBolha({required this.reflexo, required this.arcoIris});

  static const espessura = 1.5;

  final Color reflexo;
  final List<Color> arcoIris;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawOval(
      area,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.55, -0.6),
          radius: 0.55,
          colors: [
            reflexo.withValues(alpha: 0.55),
            reflexo.withValues(alpha: 0),
          ],
        ).createShader(area),
    );
    canvas.drawOval(
      area.deflate(espessura / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = espessura
        ..shader = SweepGradient(
          colors: arcoIris,
          transform: const GradientRotation(-pi / 4),
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(PeliculaBolha anterior) =>
      anterior.reflexo != reflexo || anterior.arcoIris.first != arcoIris.first;
}
