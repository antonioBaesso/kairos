import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

/// Tela inicial. O mapa com as bolhas entra aqui.
class TelaMapa extends StatelessWidget {
  const TelaMapa({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Com texto grande em tela estreita, encolhe em vez de cortar
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Kairos',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: Espacos.md),
            child: SeloDemonstracao(),
          ),
        ],
      ),
      body: const SafeArea(
        child: Aviso(
          icone: Icons.map_outlined,
          titulo: 'Seu mapa vai aparecer aqui',
          texto: 'Os lugares próximos vão ficar em bolhas ao seu redor.',
        ),
      ),
    );
  }
}
