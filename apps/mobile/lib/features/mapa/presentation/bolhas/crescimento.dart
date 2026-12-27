import 'package:kairos/core/widgets/movimento.dart';
import 'package:material_ui/material_ui.dart';

/// Faz a bolha brotar quando aparece e mudar de tamanho aos poucos quando o
/// lugar abre, fecha ou fica mais perto. O centro dela não sai do lugar.
class Crescimento extends StatefulWidget {
  const Crescimento({
    required this.diametro,
    required this.altura,
    required this.ordem,
    required this.child,
    super.key,
  });

  final double diametro;

  /// Altura do filho, com a bolha no alto e os rótulos embaixo.
  final double altura;

  /// Posição na fila de entrada; as mais próximas vêm primeiro.
  final int ordem;
  final Widget child;

  @override
  State<Crescimento> createState() => _CrescimentoState();
}

class _CrescimentoState extends State<Crescimento>
    with SingleTickerProviderStateMixin {
  static const _duracao = Duration(milliseconds: 480);
  static const _intervalo = Duration(milliseconds: 45);
  static const _maiorFila = 10;

  late final _tempo = AnimationController(vsync: this);
  late Animation<double> _escala;
  late Animation<double> _opacidade;
  bool _comecou = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_comecou) {
      if (semMovimento(context)) _tempo.value = 1;
      return;
    }
    _comecou = true;
    final espera = _intervalo * widget.ordem.clamp(0, _maiorFila);
    final total = _duracao + espera;
    final inicio = espera.inMilliseconds / total.inMilliseconds;
    _escala = Tween<double>(begin: 0.4, end: 1).animate(
      CurvedAnimation(
        parent: _tempo,
        curve: Interval(inicio, 1, curve: Curves.easeOutBack),
      ),
    );
    _opacidade = CurvedAnimation(
      parent: _tempo,
      curve: Interval(inicio, (1 + inicio) / 2, curve: Curves.easeOut),
    );
    _animar(total);
  }

  @override
  void didUpdateWidget(Crescimento anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.diametro == widget.diametro) return;
    // Parte do tamanho que está na tela agora
    final agora = _escala.value * anterior.diametro / widget.diametro;
    _escala = Tween<double>(
      begin: agora,
      end: 1,
    ).animate(CurvedAnimation(parent: _tempo, curve: Curves.easeInOutCubic));
    _opacidade = kAlwaysCompleteAnimation;
    _animar(_duracao);
  }

  void _animar(Duration duracao) {
    if (semMovimento(context)) {
      _tempo.value = 1;
    } else {
      _tempo
        ..duration = duracao
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacidade,
    alwaysIncludeSemantics: true,
    child: ScaleTransition(
      scale: _escala,
      alignment: Alignment(0, widget.diametro / widget.altura - 1),
      child: widget.child,
    ),
  );
}
