import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Avisa a altura do filho sempre que ela muda.
class Medida extends SingleChildRenderObjectWidget {
  const Medida({required this.aoMudar, required super.child, super.key});

  final ValueChanged<double> aoMudar;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMedida(aoMudar);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMedida).aoMudar = aoMudar;
}

class _RenderMedida extends RenderProxyBox {
  _RenderMedida(this.aoMudar);

  ValueChanged<double> aoMudar;
  double? _anterior;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _anterior) return;
    _anterior = size.height;
    // Durante o layout não se pode reconstruir nada
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) aoMudar(size.height);
    });
  }
}
