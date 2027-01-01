import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Enquanto está na tela, o Android não deixa fotografá-la nem a mostra nos
/// recentes. O iOS não oferece isso; lá a senha só fica escondida no campo.
class TelaSemCaptura extends StatefulWidget {
  const TelaSemCaptura({required this.child, super.key});

  final Widget child;

  static const canal = MethodChannel('kairos/tela');

  /// Uma tela pode entrar antes de a outra sair.
  static int _abertas = 0;

  static Future<void> _mudou(int quantas) async {
    final antes = _abertas > 0;
    _abertas += quantas;
    final agora = _abertas > 0;
    if (antes == agora) return;
    try {
      await canal.invokeMethod<void>('semCaptura', agora);
    } on PlatformException {
      // A senha continua escondida no campo
    } on MissingPluginException {
      // Idem
    }
  }

  @override
  State<TelaSemCaptura> createState() => _TelaSemCapturaState();
}

class _TelaSemCapturaState extends State<TelaSemCaptura> {
  @override
  void initState() {
    super.initState();
    TelaSemCaptura._mudou(1);
  }

  @override
  void dispose() {
    TelaSemCaptura._mudou(-1);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
