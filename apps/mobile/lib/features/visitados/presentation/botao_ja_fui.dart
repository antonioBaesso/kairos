import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/recado_erro.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../application/meus_visitados.dart';
import '../domain/visita.dart';

/// "Marcado em 28/12/2026": quando a pessoa marcou, e não quando foi.
String marcadoEm(Visita v) {
  final dia = diaEscrito(diaDe(v.marcada.toLocal()));
  return tr('Marked on $dia', 'Marcado em $dia');
}

/// Botão do painel do lugar. Tocar de novo desmarca.
class BotaoJaFui extends ConsumerStatefulWidget {
  const BotaoJaFui(this.lugar, {required this.ficticio, super.key});

  final PontoInteresse lugar;
  final bool ficticio;

  @override
  ConsumerState<BotaoJaFui> createState() => _BotaoJaFuiState();
}

class _BotaoJaFuiState extends ConsumerState<BotaoJaFui> {
  String? _erro;

  Future<void> _trocar(Visita? visita) async {
    final visitados = ref.read(meusVisitadosProvider.notifier);
    final resultado = visita == null
        ? await visitados.marcar(widget.lugar, ficticio: widget.ficticio)
        : await visitados.tirar(visita.chave);
    if (!mounted) return;
    setState(
      () => _erro = switch (resultado) {
        Ok() => null,
        Erro(:final falha) => falha.mensagem,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visita = switch (ref.watch(meusVisitadosProvider)) {
      final VisitadosProntos p => p.de(
        chaveDoLugar(widget.lugar, ficticio: widget.ficticio),
      ),
      _ => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RecadoErro(_erro),
        Semantics(
          toggled: visita != null,
          child: TextButton.icon(
            icon: Icon(
              visita == null ? Icons.check_circle_outline : Icons.check_circle,
            ),
            label: Text(
              visita == null
                  ? tr("I've been here", 'Já fui aqui')
                  : [
                      tr("You've been here", 'Você já foi'),
                      marcadoEm(visita),
                    ].join(' · '),
            ),
            onPressed: () => _trocar(visita),
          ),
        ),
      ],
    );
  }
}
