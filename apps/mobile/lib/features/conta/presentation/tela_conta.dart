import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minha_conta.dart';
import '../domain/conta.dart';
import 'confirmar_email.dart';
import 'sobre_a_demonstracao.dart';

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
      SemConta() => const _SemConta(),
      ComConta(:final conta) => _ComConta(conta),
    },
  );
}

class _SemConta extends StatelessWidget {
  const _SemConta();

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(Espacos.md),
      children: [
        const SobreADemonstracao(),
        const SizedBox(height: Espacos.sm),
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
          if (conta.verificado)
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                tr('Email verified', 'E-mail confirmado'),
                style: textos.bodyMedium,
              ),
            )
          else
            AvisoDeConfirmacao(aoConferir: conferir),
        ],
      ),
    );
  }
}
