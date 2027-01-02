import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/linha_escolha.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/conversa.dart';
import '../application/memoria.dart';
import '../domain/plano.dart';
import 'falas.dart';

/// A cidade escolhida em que falta saber como a pessoa se desloca. Nula também
/// com a opção desligada.
String? cidadeSemTransporte(WidgetRef ref) {
  final cidade = ref.watch(cidadeDoTransporteProvider);
  return ref.watch(memoriaProvider.select((m) => m.faltaTransporteEm(cidade)))
      ? cidade
      : null;
}

/// Pergunta como a pessoa se desloca na cidade que escolheu.
class PerguntaDoTransporte extends ConsumerStatefulWidget {
  const PerguntaDoTransporte(this.cidade, {super.key});

  final String cidade;

  @override
  ConsumerState<PerguntaDoTransporte> createState() =>
      _PerguntaDoTransporteState();
}

class _PerguntaDoTransporteState extends ConsumerState<PerguntaDoTransporte> {
  String? _erro;

  Future<void> _responder(Transporte t, String cidade) async {
    final gravou = await ref
        .read(memoriaProvider.notifier)
        .preferir(t, cidade: cidade);
    if (!mounted) return;
    setState(() => _erro = _mensagem(gravou));
  }

  @override
  Widget build(BuildContext context) {
    final cidade = widget.cidade;
    final textos = Theme.of(context).textTheme;
    return Balao(
      cor: CoresApp.of(context).superficieDestaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              'How do you get around in $cidade?',
              'Como você se desloca em $cidade?',
            ),
            style: textos.titleMedium,
          ),
          const SizedBox(height: Espacos.xs),
          Wrap(
            spacing: Espacos.xs,
            runSpacing: Espacos.xs,
            children: [
              for (final t in Transporte.values)
                FilledButton(
                  onPressed: () => _responder(t, cidade),
                  child: Text(t.nome, textAlign: TextAlign.center),
                ),
            ],
          ),
          const SizedBox(height: Espacos.xs),
          Text(
            tr(
              "I'll remember it for this city. To change it, delete it in the assistant memory and I'll ask again.",
              'Eu lembro para esta cidade. Para trocar, apague na memória do '
                  'assistente e eu pergunto de novo.',
            ),
            style: textos.bodyMedium?.copyWith(
              color: CoresApp.of(context).textoSecundario,
            ),
          ),
          RecadoErro(_erro),
        ],
      ),
    );
  }
}

/// Nas configurações: liga e desliga um transporte para cada cidade.
class EscolhaTransportePorCidade extends ConsumerStatefulWidget {
  const EscolhaTransportePorCidade({super.key});

  @override
  ConsumerState<EscolhaTransportePorCidade> createState() =>
      _EscolhaTransportePorCidadeState();
}

class _EscolhaTransportePorCidadeState
    extends ConsumerState<EscolhaTransportePorCidade> {
  String? _erro;

  Future<void> _mudar(bool ligado) async {
    final gravou = await ref
        .read(memoriaProvider.notifier)
        .lembrarPorCidade(ligado: ligado);
    if (!mounted) return;
    setState(() => _erro = _mensagem(gravou));
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LinhaEscolha(
        titulo: tr(
          'Remember transport for each city',
          'Lembrar o transporte de cada cidade',
        ),
        detalhe: tr(
          'When you choose another city, the assistant asks how you get around there. When off, it uses the same one everywhere.',
          'Ao escolher outra cidade, o assistente pergunta como você se '
              'desloca nela. Desligado, ele usa o mesmo em toda parte.',
        ),
        ligada: ref.watch(memoriaProvider.select((m) => m.transportePorCidade)),
        aoMudar: _mudar,
      ),
      RecadoErro(_erro),
    ],
  );
}

String? _mensagem(Result<void> gravou) => switch (gravou) {
  Ok() => null,
  Erro(:final falha) => falha.mensagem,
};
