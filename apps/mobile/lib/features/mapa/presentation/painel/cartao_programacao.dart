import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/agenda.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';

/// "O que fazer agora": só fatos informados pela fonte.
class CartaoProgramacao extends StatelessWidget {
  const CartaoProgramacao(this.lugar, this.agora, {super.key});

  final PontoInteresse lugar;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final fuso = lugar.fusoMinutos;
    final (quando, programacao) = switch (OQueFazer.em(lugar, agora)) {
      Acontecendo(programacao: final p, :final ate) => (
        tr(
          'Now, until ${ateQuando(ate, agora, fuso)}',
          'Agora, até ${ateQuando(ate, agora, fuso)}',
        ),
        p,
      ),
      EmBreve(programacao: final p) => (
        tr(
          'Starts ${quandoComeca(p.inicio, agora, fuso)}',
          'Começa ${quandoComeca(p.inicio, agora, fuso)}',
        ),
        p,
      ),
      SemProgramacao() => (null, null),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Espacos.md),
      decoration: BoxDecoration(
        color: cores.painelCartao,
        borderRadius: BorderRadius.circular(Cantos.painel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              tr('What to do now', 'O que fazer agora'),
              style: textos.labelSmall?.copyWith(color: cores.acao),
            ),
          ),
          const SizedBox(height: Espacos.xxs),
          if (programacao == null || quando == null)
            Text(
              tr('No events listed', 'Sem programação informada'),
              style: textos.bodyMedium,
            )
          else ...[
            Text(programacao.titulo, style: textos.titleLarge),
            Text(
              quando,
              style: textos.bodyMedium?.copyWith(
                color: cores.acao,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (programacao.descricao.isNotEmpty) ...[
              const SizedBox(height: Espacos.xs),
              Text(
                programacao.descricao,
                style: textos.bodyMedium?.copyWith(
                  color: cores.textoSecundario,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
