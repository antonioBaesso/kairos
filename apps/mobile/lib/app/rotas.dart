import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/assistente/presentation/tela_memoria.dart';
import 'package:kairos/features/configuracoes/presentation/tela_configuracoes.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/tela_explorar.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:kairos/features/viagens/presentation/formulario_viagem.dart';
import 'package:kairos/features/viagens/presentation/tela_viagem.dart';
import 'package:kairos/features/viagens/presentation/tela_viagens.dart';
import 'package:material_ui/material_ui.dart';

final rotasProvider = Provider<GoRouter>((ref) {
  final rotas = GoRouter(
    initialLocation: Caminhos.mapa,
    routes: [
      GoRoute(
        path: Caminhos.mapa,
        builder: (context, state) => const TelaMapa(),
      ),
      GoRoute(
        path: Caminhos.explorar,
        builder: (context, state) => const TelaExplorar(),
      ),
      GoRoute(
        path: Caminhos.assistente,
        builder: (context, state) => const TelaAssistente(),
      ),
      GoRoute(
        path: Caminhos.configuracoes,
        builder: (context, state) => const TelaConfiguracoes(),
      ),
      GoRoute(
        path: Caminhos.memoria,
        builder: (context, state) => const TelaMemoria(),
      ),
      GoRoute(
        path: Caminhos.viagens,
        builder: (context, state) => const TelaViagens(),
      ),
      GoRoute(
        path: Caminhos.novaViagem,
        builder: (context, state) => const TelaFormularioViagem(),
      ),
      GoRoute(
        path: Caminhos.viagem(':id'),
        builder: (context, state) => TelaViagem(
          state.pathParameters['id']!,
          verNoMapa: (context, centro, [lugar]) =>
              _verNoMapa(ref, context, centro, lugar),
        ),
      ),
      GoRoute(
        path: Caminhos.editarViagem(':id'),
        builder: (context, state) =>
            TelaFormularioViagem(id: state.pathParameters['id']),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Aviso(
          icone: Icons.wrong_location_outlined,
          titulo: tr('Page not found', 'Página não encontrada'),
          texto: tr(
            'This address does not exist in Kairos.',
            'Este endereço não existe no Kairos.',
          ),
          acao: FilledButton(
            onPressed: () => context.go(Caminhos.mapa),
            child: Text(tr('Back to start', 'Voltar ao início')),
          ),
        ),
      ),
    ),
  );
  ref.onDispose(rotas.dispose);
  return rotas;
});

Future<void> _verNoMapa(
  Ref ref,
  BuildContext context,
  Cidade centro,
  LugarGuardado? lugar,
) async {
  final navegador = Navigator.of(context, rootNavigator: true);
  ref.read(localAtualProvider.notifier).escolherCidade(centro);
  context.go(Caminhos.mapa);
  if (lugar == null) return;
  // O painel precisa abrir sobre o mapa, depois de as outras telas saírem
  await WidgetsBinding.instance.endOfFrame;
  if (!navegador.mounted) return;
  await abrirPainel(navegador.context, lugar.ponto, ficticio: lugar.ficticio);
}
