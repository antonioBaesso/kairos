import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/pagina.dart';
import 'package:material_ui/material_ui.dart';

import '../application/minha_conta.dart';
import '../domain/conta.dart';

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
      SemConta() => Aviso(
        icone: Icons.person_outline,
        titulo: tr("You're not signed in", 'Você não entrou numa conta'),
        texto: tr(
          'You can use the whole app like this.',
          'Você pode usar o app inteiro assim.',
        ),
      ),
      ComConta(:final conta) => Aviso(
        icone: Icons.person_outline,
        titulo: tr("You're signed in", 'Você entrou na conta'),
        texto: conta.email,
      ),
    },
  );
}
