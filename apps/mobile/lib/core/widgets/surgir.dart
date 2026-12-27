import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// Aparece subindo um pouco, um item depois do outro. Com "reduzir movimento",
/// já está no lugar.
class Surgir extends StatelessWidget {
  const Surgir({required this.ordem, required this.child, super.key});

  static const _duracao = Duration(milliseconds: 320);
  static const _intervalo = Duration(milliseconds: 60);
  static const _subida = 16.0;

  /// Posição na fila, a partir de zero.
  final int ordem;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final espera = _intervalo * ordem;
    final total = _duracao + espera;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: semMovimento(context) ? Duration.zero : total,
      curve: Interval(
        espera.inMilliseconds / total.inMilliseconds,
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (_, t, filho) => Opacity(
        opacity: t,
        alwaysIncludeSemantics: true,
        child: Transform.translate(
          offset: Offset(0, _subida * (1 - t)),
          child: filho,
        ),
      ),
      child: child,
    );
  }
}
