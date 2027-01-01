import 'dart:math';

import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/movimento.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ponto_interesse.dart';
import '../widgets/foto_lugar.dart';
import 'aparencia_categoria.dart';

/// Disco da bolha: foto, película de sabão e ícone da categoria.
class BolhaLugar extends StatelessWidget {
  const BolhaLugar(
    this.lugar, {
    this.destaque = false,
    this.favorito = false,
    super.key,
  });

  final PontoInteresse lugar;

  /// Combina com a pessoa: ganha uma borda em zigue-zague por fora do aro.
  final bool destaque;

  /// Ganha um coração no alto à direita.
  final bool favorito;

  static const _aro = 4.0;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final disco = CustomPaint(
      painter: AroBolha(
        aro: cores.pelicula,
        zigzag: destaque ? cores.acao : null,
      ),
      child: Padding(
        padding: EdgeInsets.all(
          destaque ? AroBolha.larguraDoZigzag + _aro / 2 : _aro,
        ),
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
            child: ClipOval(
              child: FotoLugar(
                lugar,
                tamanhoIcone: limites.maxWidth * 0.36,
                sobreFoto: Align(
                  alignment: const Alignment(0, 0.86),
                  child: _SeloCategoria(lugar.categoria),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        disco,
        Align(
          alignment: Alignment.topRight,
          child: AnimatedSwitcher(
            duration: semMovimento(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (filho, tamanho) =>
                ScaleTransition(scale: tamanho, child: filho),
            child: favorito ? const _Coracao() : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// A marca de favorito. Salta quando a pessoa toca no coração do painel.
class _Coracao extends StatelessWidget {
  const _Coracao();

  /// Na menor bolha, ainda dá para reconhecer a forma.
  static const _icone = 14.0;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cores.acao,
        border: Border.all(color: cores.pelicula, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(Icons.favorite, color: cores.sobreAcao, size: _icone),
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

/// O fundo claro da bolha e, se ela combina com a pessoa, pontas em volta: a
/// forma a distingue também para quem não percebe a cor.
final class AroBolha extends CustomPainter {
  const AroBolha({required this.aro, required this.zigzag});

  static const larguraDoZigzag = 6.5;
  static const _pontas = 5.0;

  /// De uma ponta à outra. Igual em toda bolha: as maiores têm mais pontas.
  static const _passo = 10.0;

  final Color aro;

  /// A cor das pontas. Nula em bolha sem destaque.
  final Color? zigzag;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final raio = size.shortestSide / 2;
    if (zigzag case final cor?) {
      final vertices = (2 * pi * raio / _passo).round() * 2;
      canvas.drawPath(
        Path()..addPolygon([
          for (var i = 0; i < vertices; i++)
            centro +
                Offset.fromDirection(
                  2 * pi * i / vertices - pi / 2,
                  i.isEven ? raio : raio - _pontas,
                ),
        ], true),
        Paint()..color = cor,
      );
    }
    canvas.drawCircle(
      centro,
      zigzag == null ? raio : raio - larguraDoZigzag,
      Paint()..color = aro,
    );
  }

  @override
  bool shouldRepaint(AroBolha anterior) =>
      anterior.aro != aro || anterior.zigzag != zigzag;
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
