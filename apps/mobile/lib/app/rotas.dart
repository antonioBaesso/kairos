import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

const _inicio = '/';

final rotasProvider = Provider<GoRouter>((ref) {
  final rotas = GoRouter(
    initialLocation: _inicio,
    routes: [
      GoRoute(path: _inicio, builder: (context, state) => const TelaMapa()),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: SafeArea(
        child: Aviso(
          icone: Icons.wrong_location_outlined,
          titulo: 'Página não encontrada',
          texto: 'Este endereço não existe no Kairos.',
          acao: FilledButton(
            onPressed: () => context.go(_inicio),
            child: const Text('Voltar ao início'),
          ),
        ),
      ),
    ),
  );
  ref.onDispose(rotas.dispose);
  return rotas;
});
