import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/encolhe_ao_tocar.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/layout_bolhas.dart';
import '../../domain/ponto_interesse.dart';
import '../textos.dart';
import 'bolha_lugar.dart';

/// A bolha de um lugar, com o nome e a distância embaixo.
class BolhaComRotulo extends StatelessWidget {
  const BolhaComRotulo({
    required this.lugar,
    required this.doGosto,
    required this.favorito,
    required this.metros,
    required this.diametro,
    required this.largura,
    required this.agora,
    required this.aoTocar,
    super.key,
  });

  final PontoInteresse lugar;
  final bool doGosto;
  final bool favorito;
  final double metros;
  final double diametro;
  final double largura;
  final DateTime agora;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Semantics(
      container: true,
      button: true,
      onTap: aoTocar,
      label: lugarFalado(
        lugar,
        metros,
        agora,
        doGosto: doGosto,
        favorito: favorito,
      ),
      excludeSemantics: true,
      child: EncolheAoTocar(
        aoTocar: aoTocar,
        child: Column(
          children: [
            SizedBox.square(
              dimension: diametro,
              child: BolhaLugar(lugar, destaque: doGosto, favorito: favorito),
            ),
            const SizedBox(height: Espacos.xxs / 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              // Encolhe até 80% e só então abrevia; o nome inteiro está no
              // painel e no leitor de tela
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: largura / 0.8),
                child: _Etiqueta(
                  lugar.nome,
                  fundo: cores.texto,
                  cor: cores.fundo,
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: _Etiqueta(
                distanciaCurta(metros),
                fundo: cores.superficie,
                cor: cores.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, {required this.fundo, required this.cor});

  final String texto;
  final Color fundo;
  final Color cor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: fundo, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Espacos.xs, vertical: 1),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor),
      ),
    ),
  );
}

/// Os lugares que não couberam, como "+12".
class BolhaDoGrupo extends StatelessWidget {
  const BolhaDoGrupo(this.grupo, {required this.aoTocar, super.key});

  final GrupoBolhas grupo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final n = grupo.lugares.length;
    return Semantics(
      container: true,
      button: true,
      onTap: aoTocar,
      label:
          '${n == 1 ? tr('1 more place', 'Mais 1 lugar') : tr('$n more places', 'Mais $n lugares')}: '
          '${grupo.lugares.map((l) => l.nome).join(', ')}',
      excludeSemantics: true,
      child: EncolheAoTocar(
        aoTocar: aoTocar,
        child: Align(
          alignment: Alignment.topCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: cores.acao,
              border: Border.all(color: cores.pelicula, width: Espacos.xxs),
            ),
            child: SizedBox.square(
              dimension: Bolha.menorDiametro,
              child: Padding(
                padding: const EdgeInsets.all(Espacos.xs),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    grupo.rotulo,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: cores.sobreAcao),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
