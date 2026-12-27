import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/memoria.dart';
import '../domain/plano.dart';

/// O que o assistente lembra da pessoa, para ver, mudar e apagar.
class TelaMemoria extends ConsumerStatefulWidget {
  const TelaMemoria({super.key});

  @override
  ConsumerState<TelaMemoria> createState() => _TelaMemoriaState();
}

class _TelaMemoriaState extends ConsumerState<TelaMemoria> {
  String? _erro;

  Future<void> _fazer(
    Future<Result<void>> Function(MemoriaDaPessoa) acao,
  ) async {
    final gravou = await acao(ref.read(memoriaProvider.notifier));
    if (!mounted) return;
    setState(
      () => _erro = switch (gravou) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final memoria = ref.watch(memoriaProvider);
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    Widget titulo(String texto) =>
        Semantics(header: true, child: Text(texto, style: textos.titleLarge));
    return Pagina(
      titulo: 'Memória',
      child: ListView(
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          Text(
            'O assistente aprende com a conversa. Isto fica só neste aparelho '
            'e vai junto quando você pede um roteiro.',
            style: secundario,
          ),
          const SizedBox(height: Espacos.md),
          titulo('Como você se desloca'),
          RadioGroup<Transporte>(
            groupValue: memoria.transporte,
            onChanged: (t) => _fazer((m) => m.preferir(t)),
            child: Column(
              children: [
                for (final t in Transporte.values)
                  RadioListTile(
                    value: t,
                    contentPadding: EdgeInsets.zero,
                    title: Text(t.nome, style: textos.bodyMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Espacos.md),
          titulo('O que você contou'),
          if (memoria.gostos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Espacos.sm),
              child: Text(
                'Nada ainda. Conte do que você gosta na conversa.',
                style: secundario,
              ),
            ),
          for (final g in memoria.gostos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(g, style: textos.bodyMedium),
              trailing: IconButton(
                tooltip: 'Apagar: $g',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _fazer((m) => m.esquecer(g)),
              ),
            ),
          RecadoErro(_erro),
          if (!memoria.vazia)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _fazer((m) => m.esquecerTudo()),
                child: const Text('Apagar tudo'),
              ),
            ),
        ],
      ),
    );
  }
}
