import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tela_sem_captura.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:material_ui/material_ui.dart';

import '../application/excluir_conta.dart';
import 'campos_da_conta.dart';
import 'sobre_a_demonstracao.dart';

class TelaExcluirConta extends ConsumerStatefulWidget {
  const TelaExcluirConta({super.key});

  @override
  ConsumerState<TelaExcluirConta> createState() => _TelaExcluirContaState();
}

class _TelaExcluirContaState extends ConsumerState<TelaExcluirConta> {
  final _senha = TextEditingController();
  bool _tentou = false;

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  Future<void> _excluir() async {
    setState(() => _tentou = true);
    if (_senha.text.isEmpty) return;
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr('Delete your account for good?', 'Excluir a conta de vez?'),
        ),
        content: Text(
          tr(
            'Your account and the comments in it will be gone. This cannot be undone.',
            'A sua conta e os comentários dela somem. Não dá para desfazer.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete for good', 'Excluir de vez')),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;
    await ref.read(excluirContaProvider.notifier).excluir(_senha.text);
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(excluirContaProvider);
    return TelaSemCaptura(
      child: Pagina(
        titulo: tr('Delete account', 'Excluir conta'),
        child: switch (estado) {
          ContaExcluida() => Aviso(
            icone: Icons.check_circle_outline,
            titulo: tr('Account deleted', 'Conta excluída'),
            texto: tr(
              'The comments in it are gone too. What is on this phone, such as favorites and trips, is still here.',
              'Os comentários dela também sumiram. O que é deste celular, como '
                  'favoritos e viagens, continua aqui.',
            ),
            anunciar: true,
            acao: FilledButton(
              onPressed: () => context.pop(),
              child: Text(tr('Done', 'Pronto')),
            ),
          ),
          AntesDeExcluir(
            :final excluindo,
            :final falha,
            :final comentariosApagados,
          ) =>
            Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(Espacos.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Espacos.sm,
                      children: [
                        const SobreADemonstracao(),
                        for (final paragrafo in _explicacao)
                          Text(
                            paragrafo,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        if (comentariosApagados && !excluindo)
                          Semantics(
                            container: true,
                            liveRegion: true,
                            child: Text(
                              tr(
                                'The comments in it were deleted, but the account still exists. Try again to finish.',
                                'Os comentários dela já foram apagados, mas a '
                                    'conta ainda existe. Tente de novo para '
                                    'terminar.',
                              ),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ListenableBuilder(
                          listenable: _senha,
                          builder: (context, _) => CampoSenha(
                            controle: _senha,
                            enviando: excluindo,
                            rotulo: tr('Your password', 'A sua senha'),
                            erro: _tentou && _senha.text.isEmpty
                                ? tr(
                                    'Type your password.',
                                    'Digite a sua senha.',
                                  )
                                : null,
                            aoConfirmar: _excluir,
                          ),
                        ),
                        FilledButton(
                          onPressed: excluindo ? null : _excluir,
                          child: Text(
                            excluindo
                                ? tr('Deleting…', 'Excluindo…')
                                : tr(
                                    'Delete my account',
                                    'Excluir a minha conta',
                                  ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                RecadoErro(falha?.mensagem),
              ],
            ),
        },
      ),
    );
  }

  static List<String> get _explicacao => [
    tr(
      'This deletes your account and every comment in it, on all phones. It cannot be undone.',
      'Isto exclui a sua conta e todos os comentários dela, em todos os '
          'celulares. Não dá para desfazer.',
    ),
    tr(
      'Comments you wrote without an account and never brought into it are not deleted.',
      'Os comentários que você escreveu sem conta e não levou para ela não são '
          'apagados.',
    ),
    tr(
      'Your favorites, trips, itineraries, visited places and the assistant memory are not part of the account. They stay on this phone. To delete them too, clear the app data in the phone settings, or uninstall Kairos.',
      'Favoritos, viagens, roteiros, lugares visitados e a memória do assistente não são da conta: '
          'continuam neste celular. Para apagá-los também, limpe os dados do '
          'app nas configurações do celular ou desinstale o Kairos.',
    ),
  ];
}
