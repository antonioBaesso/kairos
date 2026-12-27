import 'package:material_ui/material_ui.dart';

import 'movimento.dart';

/// Encolhe um pouco enquanto o dedo está em cima e volta com leveza.
class EncolheAoTocar extends StatefulWidget {
  const EncolheAoTocar({required this.aoTocar, required this.child, super.key});

  static const escala = 0.94;

  final VoidCallback aoTocar;
  final Widget child;

  @override
  State<EncolheAoTocar> createState() => _EncolheAoTocarState();
}

class _EncolheAoTocarState extends State<EncolheAoTocar> {
  bool _tocando = false;

  void _tocar(bool tocando) => setState(() => _tocando = tocando);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _tocar(true),
    onTapUp: (_) => _tocar(false),
    onTapCancel: () => _tocar(false),
    onTap: widget.aoTocar,
    child: AnimatedScale(
      scale: _tocando ? EncolheAoTocar.escala : 1,
      duration: semMovimento(context)
          ? Duration.zero
          : Duration(milliseconds: _tocando ? 120 : 280),
      curve: _tocando ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}
