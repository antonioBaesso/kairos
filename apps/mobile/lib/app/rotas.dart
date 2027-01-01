import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/assistente/presentation/tela_memoria.dart';
import 'package:kairos/features/conta/presentation/convite_para_entrar.dart';
import 'package:kairos/features/conta/presentation/tela_conta.dart';
import 'package:kairos/features/conta/presentation/tela_entrar.dart';
import 'package:kairos/features/conta/presentation/tela_excluir_conta.dart';
import 'package:kairos/features/conta/presentation/tela_recuperar_senha.dart';
import 'package:kairos/features/configuracoes/presentation/tela_configuracoes.dart';
import 'package:kairos/features/favoritos/presentation/tela_favoritos.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/tela_explorar.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiros.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:kairos/features/viagens/presentation/formulario_viagem.dart';
import 'package:kairos/features/viagens/presentation/tela_viagem.dart';
import 'package:kairos/features/viagens/presentation/tela_viagens.dart';
import 'package:kairos/features/visitados/presentation/tela_visitados.dart';
import 'package:material_ui/material_ui.dart';

final rotasProvider = Provider<GoRouter>((ref) {
  final rotas = GoRouter(
    initialLocation: Caminhos.mapa,
    routes: [
      GoRoute(
        path: Caminhos.mapa,
        builder: (context, state) => const ConviteParaEntrar(child: TelaMapa()),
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
        path: Caminhos.conta,
        builder: (context, state) => const TelaConta(),
      ),
      GoRoute(
        path: Caminhos.entrar,
        builder: (context, state) => const TelaEntrar(),
      ),
      GoRoute(
        path: Caminhos.criarConta,
        builder: (context, state) => const TelaEntrar(criar: true),
      ),
      GoRoute(
        path: Caminhos.excluirConta,
        builder: (context, state) => const TelaExcluirConta(),
      ),
      GoRoute(
        path: Caminhos.recuperarSenha,
        // O e-mail não vai no endereço, que pode ser registrado
        builder: (context, state) => TelaRecuperarSenha(
          email: switch (state.extra) {
            final String email => email,
            _ => '',
          },
        ),
      ),
      GoRoute(
        path: Caminhos.memoria,
        builder: (context, state) => const TelaMemoria(),
      ),
      GoRoute(
        path: Caminhos.favoritos,
        builder: (context, state) => TelaFavoritos(
          miniatura: (lugar) =>
              FotoLugar(lugar, tamanhoIcone: Tamanhos.iconeMedio),
          abrir: (context, favorito) =>
              abrirPainel(context, favorito.ponto, ficticio: favorito.ficticio),
          verNoMapa: (context, favorito) => _verNoMapa(
            ref,
            context,
            favorito.centro,
            (ponto: favorito.ponto, ficticio: favorito.ficticio),
          ),
        ),
      ),
      GoRoute(
        path: Caminhos.visitados,
        builder: (context, state) => TelaVisitados(
          miniatura: (lugar) =>
              FotoLugar(lugar, tamanhoIcone: Tamanhos.iconeMedio),
          abrir: (context, visita) =>
              abrirPainel(context, visita.ponto, ficticio: visita.ficticio),
        ),
      ),
      GoRoute(
        path: Caminhos.roteiros,
        builder: (context, state) => const TelaRoteiros(),
      ),
      GoRoute(
        path: Caminhos.roteiro(':id'),
        builder: (context, state) => TelaRoteiro(
          state.pathParameters['id']!,
          abrir: (context, lugar, {required ficticio}) =>
              abrirPainel(context, lugar, ficticio: ficticio),
        ),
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

/// Abre [destino] sobre o mapa, como se a pessoa tivesse ido dele até lá, e
/// fecha o que estiver aberto: voltar leva ao mapa.
void abrirDeFora(GoRouter rotas, String destino) {
  rotas.routerDelegate.navigatorKey.currentState?.popUntil(
    (r) => r.settings is Page,
  );
  rotas.go(Caminhos.mapa);
  if (destino != Caminhos.mapa) rotas.push(destino);
}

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
