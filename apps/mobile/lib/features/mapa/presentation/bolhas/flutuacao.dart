import 'dart:math';

import 'package:kairos/core/widgets/movimento.dart';
import 'package:material_ui/material_ui.dart';

/// Relógio único do balanço das bolhas. Para com "reduzir movimento".
class RitmoFlutuacao extends StatefulWidget {
  const RitmoFlutuacao({required this.builder, super.key});

  final Widget Function(Animation<double> ritmo) builder;

  @override
  State<RitmoFlutuacao> createState() => _RitmoFlutuacaoState();
}

class _RitmoFlutuacaoState extends State<RitmoFlutuacao>
    with SingleTickerProviderStateMixin {
  late final _ritmo = AnimationController(
    vsync: this,
    duration: const Duration(minutes: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (semMovimento(context)) {
      _ritmo.value = 0;
    } else if (!_ritmo.isAnimating) {
      _ritmo.repeat();
    }
  }

  @override
  void dispose() {
    _ritmo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_ritmo);
}

/// Leva o filho numa volta lenta, que nunca passa de [alcance]. Só o deslocamento muda a cada quadro.
class Flutuacao extends StatelessWidget {
  const Flutuacao({
    required this.ritmo,
    required this.semente,
    required this.child,
    super.key,
  });

  static const alcance = 4.0;
  static const _aoLado = 1.6;
  static const _aoAlto = 3.6;

  final Animation<double> ritmo;

  /// Dá a cada bolha uma fase e um ciclo próprios, sempre os mesmos.
  final String semente;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final n = semente.codeUnits.fold(7, (a, b) => (a * 31 + b) % 10007);
    // Entre 10 e 15 voltas inteiras por minuto: ciclos de 4 a 6 segundos
    final voltas = 10 + n % 6;
    final fase = n / 10007 * 2 * pi;
    return AnimatedBuilder(
      animation: ritmo,
      builder: (_, filho) => Transform.translate(
        offset: ritmo.isAnimating
            ? Offset(
                _aoLado * sin(ritmo.value * (voltas ~/ 2) * 2 * pi + fase),
                _aoAlto * sin(ritmo.value * voltas * 2 * pi + fase),
              )
            : Offset.zero,
        child: filho,
      ),
      child: RepaintBoundary(child: child),
    );
  }
}
