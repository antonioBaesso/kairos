import 'package:kairos/core/widgets/movimento.dart';
import 'package:material_ui/material_ui.dart';

/// Onda lenta que sai de onde a pessoa está. Parada com "reduzir movimento".
class OndaDoCentro extends StatefulWidget {
  const OndaDoCentro({required this.cor, super.key});

  final Color cor;

  static const _diametro = 50.0;

  @override
  State<OndaDoCentro> createState() => _OndaDoCentroState();
}

class _OndaDoCentroState extends State<OndaDoCentro>
    with SingleTickerProviderStateMixin {
  late final _tempo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final _curva = CurvedAnimation(parent: _tempo, curve: Curves.easeOut);
  late final _escala = Tween<double>(begin: 0.5, end: 1.4).animate(_curva);
  late final _opacidade = Tween<double>(begin: 1, end: 0).animate(_curva);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (semMovimento(context)) {
      _tempo.stop();
    } else if (!_tempo.isAnimating) {
      _tempo.repeat();
    }
  }

  @override
  void dispose() {
    _curva.dispose();
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final halo = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: widget.cor),
      child: const SizedBox.square(dimension: OndaDoCentro._diametro),
    );
    return RepaintBoundary(
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          halo,
          if (!semMovimento(context))
            FadeTransition(
              opacity: _opacidade,
              child: ScaleTransition(scale: _escala, child: halo),
            ),
        ],
      ),
    );
  }
}
