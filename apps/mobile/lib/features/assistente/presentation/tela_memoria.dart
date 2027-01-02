import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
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
      titulo: tr('Memory', 'Memória'),
      child: ListView(
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          Text(
            tr(
              'The assistant learns from the conversation and from the places you choose. This stays on this device, chooses the suggestion on the map and goes along when you talk to the assistant.',
              'O assistente aprende com a conversa e com os lugares que você '
                  'escolhe. Isto fica só neste aparelho, escolhe a sugestão do '
                  'mapa e vai junto quando você fala com o assistente.',
            ),
            style: secundario,
          ),
          const SizedBox(height: Espacos.md),
          titulo(tr('How you get around', 'Como você se desloca')),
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
          if (memoria.transportePorCidade)
            for (final MapEntry(key: cidade, value: t)
                in memoria.transportes.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('$cidade: ${t.nome}', style: textos.bodyMedium),
                trailing: IconButton(
                  tooltip: tr(
                    'Delete: transport in $cidade',
                    'Apagar: transporte em $cidade',
                  ),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () =>
                      _fazer((m) => m.preferir(null, cidade: cidade)),
                ),
              ),
          const SizedBox(height: Espacos.md),
          titulo(tr('What you told me', 'O que você contou')),
          if (memoria.gostos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Espacos.sm),
              child: Text(
                tr(
                  'Nothing yet. Tell the assistant what you like.',
                  'Nada ainda. Conte do que você gosta na conversa.',
                ),
                style: secundario,
              ),
            ),
          for (final g in memoria.gostos)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(g, style: textos.bodyMedium),
              trailing: IconButton(
                tooltip: tr('Delete: $g', 'Apagar: $g'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _fazer((m) => m.esquecer(g)),
              ),
            ),
          if (memoria.costumes.isNotEmpty) ...[
            const SizedBox(height: Espacos.md),
            titulo(tr('What you often choose', 'O que você costuma escolher')),
            for (final t in memoria.costumes)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.nome, style: textos.bodyMedium),
                trailing: IconButton(
                  tooltip: tr('Delete: ${t.nome}', 'Apagar: ${t.nome}'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _fazer((m) => m.esquecerCostume(t)),
                ),
              ),
          ],
          RecadoErro(_erro),
          if (!memoria.vazia)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _fazer((m) => m.esquecerTudo()),
                child: Text(tr('Delete everything', 'Apagar tudo')),
              ),
            ),
        ],
      ),
    );
  }
}
