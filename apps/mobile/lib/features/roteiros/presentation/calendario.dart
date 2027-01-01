import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:material_ui/material_ui.dart';

/// Um mês, com um ponto nos dias marcados.
class Calendario extends StatelessWidget {
  const Calendario({
    required this.ano,
    required this.mes,
    required this.hoje,
    required this.escolhido,
    required this.marcados,
    required this.aoEscolher,
    required this.aoMudarMes,
    super.key,
  });

  final int ano;
  final int mes;
  final Dia hoje;
  final Dia? escolhido;

  /// Quantos roteiros há em cada dia.
  final Map<Dia, int> marcados;
  final ValueChanged<Dia> aoEscolher;

  /// Recebe -1 ou 1.
  final ValueChanged<int> aoMudarMes;

  @override
  Widget build(BuildContext context) {
    final primeiro = (ano: ano, mes: mes, dia: 1);
    // A semana começa no domingo
    final vazios = diaDaSemana(primeiro) % 7;
    final dias = diasEntre(primeiro, diaDe(DateTime.utc(ano, mes + 1)));
    final textos = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: tr('Previous month', 'Mês anterior'),
              icon: const Icon(Icons.chevron_left),
              onPressed: () => aoMudarMes(-1),
            ),
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                liveRegion: true,
                child: Text(
                  mesEscrito(ano, mes),
                  textAlign: TextAlign.center,
                  style: textos.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: tr('Next month', 'Próximo mês'),
              icon: const Icon(Icons.chevron_right),
              onPressed: () => aoMudarMes(1),
            ),
          ],
        ),
        // Sete colunas não crescem com o texto; a lista abaixo cresce
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Column(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final d in tr(
                      const ['S', 'M', 'T', 'W', 'T', 'F', 'S'],
                      const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'],
                    ))
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: textos.labelSmall,
                        ),
                      ),
                  ],
                ),
              ),
              for (var i = 0; i < vazios + dias; i += 7)
                Row(
                  children: [
                    for (var d = i - vazios + 1; d <= i - vazios + 7; d++)
                      Expanded(
                        child: d < 1 || d > dias
                            ? const SizedBox.shrink()
                            : _dia((ano: ano, mes: mes, dia: d)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dia(Dia d) => _Dia(
    d,
    marcados: marcados[d] ?? 0,
    hoje: d == hoje,
    escolhido: d == escolhido,
    aoTocar: () => aoEscolher(d),
  );
}

class _Dia extends StatelessWidget {
  const _Dia(
    this.dia, {
    required this.marcados,
    required this.hoje,
    required this.escolhido,
    required this.aoTocar,
  });

  final Dia dia;
  final int marcados;
  final bool hoje;
  final bool escolhido;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final frente = escolhido ? cores.sobreAcao : cores.texto;
    return Semantics(
      container: true,
      button: true,
      selected: escolhido,
      onTap: aoTocar,
      label: [
        diaEscrito(dia),
        if (hoje) tr('today', 'hoje'),
        switch (marcados) {
          0 => tr('nothing scheduled', 'nada marcado'),
          1 => tr('1 itinerary', '1 roteiro'),
          final n => tr('$n itineraries', '$n roteiros'),
        },
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Cantos.etiqueta),
        onTap: aoTocar,
        child: Ink(
          height: alvoDeToque,
          decoration: BoxDecoration(
            color: escolhido ? cores.acao : null,
            borderRadius: BorderRadius.circular(Cantos.etiqueta),
            border: hoje ? Border.all(color: cores.acao) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${dia.dia}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: frente,
                  fontWeight: marcados > 0 ? FontWeight.w800 : null,
                ),
              ),
              SizedBox.square(
                dimension: Espacos.xs,
                child: marcados == 0
                    ? null
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: escolhido ? cores.sobreAcao : cores.acao,
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
