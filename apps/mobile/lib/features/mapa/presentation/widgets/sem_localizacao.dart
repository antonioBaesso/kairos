import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/local_atual.dart';
import '../../domain/localizacao.dart';
import 'escolha_cidade.dart';

/// Explica para que serve a localização antes do pedido do sistema.
class ExplicacaoPermissao extends ConsumerWidget {
  const ExplicacaoPermissao({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.read(localAtualProvider.notifier);
    return Aviso(
      icone: Icons.near_me_outlined,
      titulo: 'Veja o que está perto de você',
      texto:
          'O Kairos usa sua localização para mostrar os lugares ao seu redor. '
          'Só com o app aberto, e ela não fica guardada.',
      acao: Column(
        children: [
          FilledButton(
            onPressed: local.permitir,
            child: const Text('Usar minha localização'),
          ),
          const SizedBox(height: Espacos.xs),
          TextButton(
            onPressed: local.preferirCidade,
            child: const Text('Escolher uma cidade'),
          ),
        ],
      ),
    );
  }
}

/// O app funciona sem localização: a pessoa escolhe a cidade.
class SemLocalizacao extends ConsumerWidget {
  const SemLocalizacao({required this.falha, super.key});

  final FalhaLocalizacao? falha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final local = ref.read(localAtualProvider.notifier);
    final servico = ref.read(servicoLocalizacaoProvider);
    final (rotulo, acao) = switch (falha?.motivo) {
      MotivoSemLocalizacao.negadaParaSempre => (
        'Abrir ajustes do app',
        servico.abrirAjustesDoApp,
      ),
      MotivoSemLocalizacao.gpsDesligado => (
        'Ligar a localização',
        servico.abrirAjustesDeLocalizacao,
      ),
      MotivoSemLocalizacao.semSinal => (
        'Tentar de novo',
        local.irParaOndeEstou,
      ),
      MotivoSemLocalizacao.negada ||
      null => ('Usar minha localização', local.permitir),
    };
    return EscolhaCidade(
      aoEscolher: local.escolherCidade,
      topo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('Escolha uma cidade', style: textos.titleLarge),
          ),
          if (falha case final falha?) ...[
            const SizedBox(height: Espacos.xs),
            Semantics(
              liveRegion: true,
              child: Text(
                falha.mensagem,
                style: textos.bodyMedium?.copyWith(
                  color: cores.textoSecundario,
                ),
              ),
            ),
          ],
          const SizedBox(height: Espacos.xs),
          TextButton(
            onPressed: acao,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(rotulo),
          ),
        ],
      ),
    );
  }
}
