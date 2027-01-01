import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:material_ui/material_ui.dart';

import '../application/convite.dart';

/// Ao abrir o app sem conta, sobe um convite para entrar sobre [child].
class ConviteParaEntrar extends ConsumerStatefulWidget {
  const ConviteParaEntrar({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ConviteParaEntrar> createState() => _ConviteParaEntrarState();
}

class _ConviteParaEntrarState extends ConsumerState<ConviteParaEntrar> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(conviteProvider, (_, convida) {
      if (convida ?? false) {
        WidgetsBinding.instance
          ..addPostFrameCallback((_) => _convidar())
          ..ensureVisualUpdate();
      }
    }, fireImmediately: true);
  }

  Future<void> _convidar() async {
    if (!mounted) return;
    final convite = ref.read(conviteProvider.notifier)..visto();
    // Aberto pelo widget da tela inicial, outra tela está por cima
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    // Chegou tarde, e a pessoa já pesquisa: fica para a próxima abertura
    if (_digitando) return;
    final escolha = await abrirFolha<_Escolha>(
      context,
      nome: tr('Sign in to your account', 'Entre na sua conta'),
      mostrarNome: true,
      child: const _Convite(),
    );
    switch (escolha) {
      case _Escolha.criar:
        if (mounted) await context.push<void>(Caminhos.criarConta);
      case _Escolha.entrar:
        if (mounted) await context.push<void>(Caminhos.entrar);
      case _Escolha.nuncaMais:
        await convite.naoMostrarMais();
      case null:
        break;
    }
  }

  static bool get _digitando =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  @override
  Widget build(BuildContext context) => widget.child;
}

enum _Escolha { criar, entrar, nuncaMais }

class _Convite extends StatelessWidget {
  const _Convite();

  @override
  Widget build(BuildContext context) {
    void fechar([_Escolha? escolha]) => Navigator.pop(context, escolha);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Espacos.md, 0, Espacos.md, Espacos.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Espacos.xs,
        children: [
          Text(
            tr(
              "With an account, your comments are yours on any phone. It's optional: the map, favorites and itineraries work without one.",
              'Com uma conta, os seus comentários são seus em qualquer '
                  'celular. É opcional: o mapa, os favoritos e os roteiros '
                  'funcionam sem ela.',
            ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: Espacos.xxs),
          FilledButton(
            onPressed: () => fechar(_Escolha.criar),
            child: Text(tr('Create account', 'Criar conta')),
          ),
          OutlinedButton(
            onPressed: () => fechar(_Escolha.entrar),
            child: Text(tr('Sign in', 'Entrar')),
          ),
          TextButton(
            onPressed: fechar,
            child: Text(tr('Not now', 'Agora não')),
          ),
          TextButton(
            onPressed: () => fechar(_Escolha.nuncaMais),
            child: Text(tr("Don't show again", 'Não mostrar de novo')),
          ),
        ],
      ),
    );
  }
}
