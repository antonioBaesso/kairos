import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/linha_escolha.dart';
import 'package:kairos/core/widgets/linha_toque.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/preferencias.dart';

/// Uma opção de outra parte do app. Ligado em `app/`.
final escolhaExtraProvider = Provider<Widget?>((ref) => null);

/// Uma opção do assistente. Ligado em `app/`.
final escolhaDoAssistenteProvider = Provider<Widget?>((ref) => null);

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
          title: Text(tr('Are you 18 or older?', 'Você tem 18 anos ou mais?')),
          content: Text(
            tr(
              'The map will start showing strip clubs, swinger clubs and adult cinemas.',
              'O mapa passa a mostrar casas de strip, casas de swing e cinemas '
                  'adultos.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Cancel', 'Cancelar')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr("I'm 18 or older", 'Tenho 18 ou mais')),
            ),
          ],
        ),
      ) ??
      false;

  Widget _titulo(String texto) => Semantics(
    header: true,
    child: Text(texto, style: Theme.of(context).textTheme.titleLarge),
  );

  @override
  Widget build(BuildContext context) {
    final escolhas = ref.watch(preferenciasProvider);
    return Pagina(
      titulo: tr('Settings', 'Configurações'),
      child: ListView(
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          _titulo(tr('Places on the map', 'Lugares no mapa')),
          const SizedBox(height: Espacos.sm),
          LinhaEscolha(
            titulo: tr(
              'Suggest places without a photo',
              'Sugerir lugares sem foto',
            ),
            detalhe: tr(
              'When off, the map and the assistant only show places with a photo. Search still finds all of them.',
              'Desligado, o mapa e o assistente mostram só lugares com foto. '
                  'A pesquisa continua encontrando todos.',
            ),
            ligada: escolhas.semFoto,
            aoMudar: (ligar) => _mudar(semFoto: ligar),
          ),
          const SizedBox(height: Espacos.xs),
          LinhaEscolha(
            titulo: tr('Show adult places', 'Mostrar lugares adultos'),
            detalhe: tr(
              'For people over 18. They appear without a photo.',
              'Para maiores de 18 anos. Eles aparecem sem foto.',
            ),
            ligada: escolhas.adultos,
            aoMudar: _mudarAdultos,
          ),
          RecadoErro(_erro),
          if (ref.watch(escolhaExtraProvider) case final extra?) ...[
            const SizedBox(height: Espacos.md),
            _titulo(tr('Notifications', 'Notificações')),
            const SizedBox(height: Espacos.sm),
            extra,
          ],
          const SizedBox(height: Espacos.md),
          _titulo(tr('About you', 'Sobre você')),
          const SizedBox(height: Espacos.sm),
          if (ref.watch(escolhaDoAssistenteProvider) case final escolha?) ...[
            escolha,
            const SizedBox(height: Espacos.xs),
          ],
          LinhaToque(
            icone: Icones.bolhas,
            titulo: tr('Assistant memory', 'Memória do assistente'),
            detalhe: tr(
              'See and delete what it remembers about you',
              'Veja e apague o que ele lembra de você',
            ),
            aoTocar: () => context.push(Caminhos.memoria),
          ),
          const SizedBox(height: Espacos.xs),
          LinhaToque(
            icone: Icones.pessoa,
            titulo: tr('Account', 'Conta'),
            detalhe: tr(
              'Optional: the app works without one',
              'Opcional: o app funciona sem ela',
            ),
            aoTocar: () => context.push(Caminhos.conta),
          ),
        ],
      ),
    );
  }
}
