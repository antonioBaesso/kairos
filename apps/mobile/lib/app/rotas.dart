import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/widgets/aviso.dart';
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
          verNoMapa: (context, destino, [lugar]) =>
              _verNoMapa(ref, context, destino, lugar),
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
          titulo: 'Página não encontrada',
          texto: 'Este endereço não existe no Kairos.',
          acao: FilledButton(
            onPressed: () => context.go(Caminhos.mapa),
            child: const Text('Voltar ao início'),
          ),
        ),
      ),
    ),
  );
  ref.onDispose(rotas.dispose);
  return rotas;
});

/// O mapa só carrega os arredores do centro: para o lugar vir com horário e
/// programação, o centro é ele, que pode ficar longe do destino.
Cidade _emVoltaDe(LugarGuardado lugar, Cidade destino) {
  final (:ponto, ficticio: _) = lugar;
  final noDestino = destino.centro.distanciaAte(ponto.local) < 50000;
  return noDestino
      ? Cidade(destino.nome, destino.regiao, ponto.local)
      : Cidade(ponto.nome, 'lugar guardado', ponto.local);
}

Future<void> _verNoMapa(
  Ref ref,
  BuildContext context,
  Cidade destino,
  LugarGuardado? lugar,
) async {
  final navegador = Navigator.of(context, rootNavigator: true);
  ref
      .read(localAtualProvider.notifier)
      .escolherCidade(lugar == null ? destino : _emVoltaDe(lugar, destino));
  context.go(Caminhos.mapa);
  if (lugar == null) return;
  // O painel precisa abrir sobre o mapa, depois de as outras telas saírem
  await WidgetsBinding.instance.endOfFrame;
  if (!navegador.mounted) return;
  await abrirPainel(navegador.context, lugar.ponto, ficticio: lugar.ficticio);
}
