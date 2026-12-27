import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';

/// Tira o mapa da cidade escolhida. [soIcone] onde o texto não cabe.
class VoltarParaOndeEstou extends ConsumerWidget {
  const VoltarParaOndeEstou({required this.soIcone, super.key});

  final bool soIcone;

  static String get _nome => tr('Back to where I am', 'Voltar para onde estou');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final voltar = ref.read(localAtualProvider.notifier).irParaOndeEstou;
    return soIcone
        ? IconButton(
            tooltip: _nome,
            style: IconButton.styleFrom(
              foregroundColor: cores.acao,
              minimumSize: const Size.square(alvoDeToque),
            ),
            icon: const Icon(Icons.my_location),
            onPressed: voltar,
          )
        : TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size.square(alvoDeToque),
            ),
            icon: Icone(Icones.voltar, cor: cores.acao),
            label: Text(_nome),
            onPressed: voltar,
          );
  }
}
