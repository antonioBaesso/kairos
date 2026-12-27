import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/teclado.dart';
import 'package:material_ui/material_ui.dart';

/// Tela com botão de voltar e título no alto, fora do mapa.
class Pagina extends StatelessWidget {
  const Pagina({
    required this.titulo,
    required this.child,
    this.acoes = const [],
    super.key,
  });

  final String titulo;
  final Widget child;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Com pouca altura, o que a pessoa digita vem primeiro
            if (!poucaAlturaAcimaDoTeclado(context))
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Espacos.md,
                  Espacos.xs,
                  Espacos.md,
                  Espacos.xs,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: tr('Back', 'Voltar'),
                      style: IconButton.styleFrom(
                        backgroundColor: cores.superficieDestaque,
                        minimumSize: const Size.square(alvoDeToque),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Cantos.campo),
                        ),
                      ),
                      icon: Icone(Icones.voltar, cor: cores.acao),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: Espacos.sm),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          titulo,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    ...acoes,
                  ],
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
