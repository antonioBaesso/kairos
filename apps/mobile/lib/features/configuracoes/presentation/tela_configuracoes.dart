import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/preferencias.dart';

/// Quais lugares aparecem no mapa e nas sugestões.
class TelaConfiguracoes extends ConsumerStatefulWidget {
  const TelaConfiguracoes({super.key});

  @override
  ConsumerState<TelaConfiguracoes> createState() => _TelaConfiguracoesState();
}

class _TelaConfiguracoesState extends ConsumerState<TelaConfiguracoes> {
  String? _erro;

  Future<void> _mudar({bool? adultos, bool? semFoto}) async {
    final gravou = await ref
        .read(preferenciasProvider.notifier)
        .mudar(adultos: adultos, semFoto: semFoto);
    if (!mounted) return;
    setState(
      () => _erro = switch (gravou) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  Future<void> _mudarAdultos(bool ligar) async {
    if (ligar && !await _maiorDeIdade()) return;
    if (mounted) await _mudar(adultos: ligar);
  }

  Future<bool> _maiorDeIdade() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Você tem 18 anos ou mais?'),
          content: const Text(
            'O mapa passa a mostrar casas de strip, casas de swing e cinemas '
            'adultos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tenho 18 ou mais'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final escolhas = ref.watch(preferenciasProvider);
    return Pagina(
      titulo: 'Configurações',
      child: ListView(
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          Semantics(
            header: true,
            child: Text(
              'Lugares no mapa',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: Espacos.sm),
          _Escolha(
            titulo: 'Sugerir lugares sem foto',
            detalhe:
                'Desligado, o mapa e o assistente mostram só lugares com foto. '
                'A pesquisa continua encontrando todos.',
            ligada: escolhas.semFoto,
            aoMudar: (ligar) => _mudar(semFoto: ligar),
          ),
          const SizedBox(height: Espacos.xs),
          _Escolha(
            titulo: 'Mostrar lugares adultos',
            detalhe: 'Para maiores de 18 anos. Eles aparecem sem foto.',
            ligada: escolhas.adultos,
            aoMudar: _mudarAdultos,
          ),
          RecadoErro(_erro),
          const SizedBox(height: Espacos.xs),
          LinhaToque(
            icone: Icones.bolhas,
            titulo: 'Memória do assistente',
            detalhe: 'Veja e apague o que ele lembra de você',
            aoTocar: () => context.push(Caminhos.memoria),
          ),
        ],
      ),
    );
  }
}

class _Escolha extends StatelessWidget {
  const _Escolha({
    required this.titulo,
    required this.detalhe,
    required this.ligada,
    required this.aoMudar,
  });

  final String titulo;
  final String detalhe;
  final bool ligada;
  final ValueChanged<bool> aoMudar;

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
