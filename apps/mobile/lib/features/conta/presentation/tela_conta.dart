import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minha_conta.dart';
import '../domain/conta.dart';
import 'confirmar_email.dart';
import 'sobre_a_demonstracao.dart';

/// O que outras partes do app oferecem a quem tem conta confirmada. Ligado em
/// `app/`.
final extrasDaContaProvider = Provider<Widget>(
  (ref) => const SizedBox.shrink(),
);

/// A conta é opcional: esta é a única tela que fala dela sem a pessoa pedir.
class TelaConta extends ConsumerWidget {
  const TelaConta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Pagina(
    titulo: tr('Account', 'Conta'),
    child: switch (ref.watch(minhaContaProvider)) {
      ContaCarregando() => Center(
        child: CircularProgressIndicator(
          semanticsLabel: tr('Loading', 'Carregando'),
        ),
      ),
      ContaIndisponivel() => Aviso(
        icone: Icons.person_off_outlined,
        titulo: tr('Accounts are off', 'Contas desligadas'),
        texto: const FalhaConta(MotivoSemConta.indisponivel).mensagem,
      ),
      SemConta(:final expirou) => _SemConta(expirou: expirou),
      ComConta(:final conta) => _ComConta(conta),
    },
  );
}

class _SemConta extends StatelessWidget {
  const _SemConta({required this.expirou});

  final bool expirou;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        const SobreADemonstracao(),
        const SizedBox(height: Espacos.sm),
        if (expirou)
          Padding(
            padding: const EdgeInsets.only(bottom: Espacos.sm),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                const FalhaConta(MotivoSemConta.sessaoExpirada).mensagem,
                style: textos.bodyMedium,
              ),
            ),
          ),
        Text(
          tr("You're not signed in", 'Você não entrou numa conta'),
          style: textos.titleLarge,
        ),
        const SizedBox(height: Espacos.xs),
        Text(
          tr(
            'You can use the whole app like this. With an account, your comments are yours on any phone.',
            'Você pode usar o app inteiro assim. Com uma conta, os seus '
                'comentários são seus em qualquer celular.',
          ),
          style: textos.bodyMedium,
        ),
        const SizedBox(height: Espacos.md),
        FilledButton(
          onPressed: () => context.push(Caminhos.criarConta),
          child: Text(tr('Create account', 'Criar conta')),
        ),
        const SizedBox(height: Espacos.sm),
        OutlinedButton(
          onPressed: () => context.push(Caminhos.entrar),
          child: Text(tr('Sign in', 'Entrar')),
        ),
      ],
    );
  }
}

class _ComConta extends ConsumerWidget {
  const _ComConta(this.conta);

  final Conta conta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final conferir = ref.read(minhaContaProvider.notifier).conferir;
    return RefreshIndicator(
      onRefresh: conferir,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Espacos.md),
        children: [
          const SobreADemonstracao(),
          const SizedBox(height: Espacos.sm),
          Text(
            tr("You're signed in as", 'Você entrou como'),
            style: textos.bodyMedium?.copyWith(color: cores.textoSecundario),
          ),
          Text(conta.email, style: textos.titleLarge),
          const SizedBox(height: Espacos.sm),
          if (conta.verificado) ...[
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                tr('Email verified', 'E-mail confirmado'),
                style: textos.bodyMedium,
              ),
            ),
            const SizedBox(height: Espacos.lg),
            ref.watch(extrasDaContaProvider),
          ] else
            AvisoDeConfirmacao(aoConferir: conferir),
          const SizedBox(height: Espacos.lg),
          const _Sair(),
          const SizedBox(height: Espacos.lg),
          TextButton(
            onPressed: () => context.push(Caminhos.excluirConta),
            child: Text(tr('Delete account', 'Excluir conta')),
          ),
        ],
      ),
    );
  }
}

class _Sair extends ConsumerStatefulWidget {
  const _Sair();

  @override
  ConsumerState<_Sair> createState() => _SairState();
}

class _SairState extends ConsumerState<_Sair> {
  bool _saindo = false;
  Falha? _falha;

  Future<void> _sair() async {
    setState(() {
      _saindo = true;
      _falha = null;
    });
    final falha = await ref.read(minhaContaProvider.notifier).sair();
    if (!mounted) return;
    setState(() {
      _saindo = false;
      _falha = falha;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Espacos.xs,
      children: [
        OutlinedButton(
          onPressed: _saindo ? null : _sair,
          child: Text(tr('Sign out', 'Sair da conta')),
        ),
        Text(
          tr(
            'Your favorites, trips and itineraries stay on this phone.',
            'Os seus favoritos, viagens e roteiros continuam neste celular.',
          ),
          style: textos.bodyMedium,
        ),
        if (_falha case final falha?)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(falha.mensagem, style: textos.bodyMedium),
          ),
      ],
    );
  }
}
