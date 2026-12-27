import 'package:material_ui/material_ui.dart';

import '../tema/cores_app.dart';
import '../tema/medidas.dart';

/// Mensagem centralizada para telas sem conteúdo: vazio, erro, sem permissão.
class Aviso extends StatelessWidget {
  const Aviso({
    required this.icone,
    required this.titulo,
    required this.texto,
    this.acao,
    this.anunciar = false,
    super.key,
  });

  final IconData icone;
  final String titulo;
  final String texto;
  final Widget? acao;

  /// Para o que aparece sem a pessoa pedir, como um erro.
  final bool anunciar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Espacos.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: alvoDeToque, color: cores.acao),
            const SizedBox(height: Espacos.md),
            Text(titulo, textAlign: TextAlign.center, style: textos.titleLarge),
            const SizedBox(height: Espacos.xs),
            Semantics(
              container: anunciar,
              liveRegion: anunciar,
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: textos.bodyMedium?.copyWith(
                  color: cores.textoSecundario,
                ),
              ),
            ),
            if (acao case final acao?) ...[
              const SizedBox(height: Espacos.lg),
              acao,
            ],
          ],
        ),
      ),
    );
  }
}
