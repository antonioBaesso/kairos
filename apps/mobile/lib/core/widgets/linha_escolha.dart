import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

/// Uma opção de ligar e desligar, com título e detalhe.
class LinhaEscolha extends StatelessWidget {
  const LinhaEscolha({
    required this.titulo,
    required this.detalhe,
    required this.ligada,
    required this.aoMudar,
    super.key,
  });

  final String titulo;
  final String detalhe;
  final bool ligada;

  /// Nulo enquanto não dá para mudar.
  final ValueChanged<bool>? aoMudar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Material(
      color: cores.superficie,
      borderRadius: BorderRadius.circular(Cantos.campo),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: ligada,
        onChanged: aoMudar,
        activeTrackColor: cores.acao,
        activeThumbColor: cores.sobreAcao,
        title: Text(titulo, style: textos.titleMedium),
        subtitle: Text(
          detalhe,
          style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
        ),
      ),
    );
  }
}
