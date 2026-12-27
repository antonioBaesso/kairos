import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:material_ui/material_ui.dart';

import '../textos.dart';

/// Nome do app, selo de demonstração e o local mostrado no mapa.
class CabecalhoMapa extends StatelessWidget {
  const CabecalhoMapa({
    required this.local,
    this.atualizadoEm,
    this.dadosFicticios = false,
    this.volta,
    this.aoExplorar,
    this.aoConfigurar,
    super.key,
  });

  final String local;

  /// Nulo enquanto não há dados.
  final DateTime? atualizadoEm;
  final bool dadosFicticios;

  /// Botão que tira o mapa da cidade escolhida.
  final Widget? volta;

  /// Abre a busca de cidade. Nulo quando ela já está na tela.
  final VoidCallback? aoExplorar;
  final VoidCallback? aoConfigurar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );
    // Deitada, a tela é baixa: tudo numa linha deixa mais espaço ao mapa
    final deitada = MediaQuery.orientationOf(context) == Orientation.landscape;
    final marca = Wrap(
      spacing: Espacos.sm,
      runSpacing: Espacos.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          // Já é grande; crescendo mais, tomaria o lugar do mapa
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text('Kairos', style: textos.headlineMedium),
          ),
        ),
        SeloDemonstracao(dadosFicticios: dadosFicticios),
      ],
    );
    final ondeEsta = Row(
      children: [
        Icone(Icones.pin, cor: cores.acao, tamanho: 16),
        const SizedBox(width: Espacos.xxs),
        Expanded(
          child: Wrap(
            spacing: Espacos.xs,
            children: [
              Text(
                local,
                style: secundario?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (atualizadoEm case final hora?)
                Text(
                  tr(
                    'Updated at ${horaEscrita(hora)}',
                    'Atualizado às ${horaEscrita(hora)}',
                  ),
                  style: secundario,
                ),
            ],
          ),
        ),
      ],
    );
    final acoes = [
      if (aoConfigurar case final abrir?)
        IconButton(
          tooltip: tr('Settings', 'Configurações'),
          style: IconButton.styleFrom(
            foregroundColor: cores.acao,
            minimumSize: const Size.square(alvoDeToque),
          ),
          onPressed: abrir,
          icon: const Icon(Icons.settings_outlined),
        ),
      if (aoExplorar case final abrir?) _Explorar(abrir),
    ];
    final conteudo = deitada
        ? Row(
            children: [
              Flexible(child: marca),
              const SizedBox(width: Espacos.md),
              Expanded(child: ondeEsta),
              ?volta,
              ...acoes,
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: marca),
                  ...acoes,
                ],
              ),
              const SizedBox(height: Espacos.xxs),
              Row(
                children: [
                  Expanded(child: ondeEsta),
                  ?volta,
                ],
              ),
            ],
          );
    return ColoredBox(
      color: cores.fundo,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Espacos.md,
            Espacos.xs,
            Espacos.md,
            Espacos.sm,
          ),
          child: conteudo,
        ),
      ),
    );
  }
}

class _Explorar extends StatelessWidget {
  const _Explorar(this.aoTocar);

  static String get _nome =>
      tr('Explore somewhere else', 'Explorar outro lugar');

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final icone = Icone(
      Icones.aviao,
      cor: cores.acao,
      tamanho: Tamanhos.iconePequeno,
    );
    final estilo = TextButton.styleFrom(
      backgroundColor: cores.superficieDestaque,
      foregroundColor: cores.acao,
      minimumSize: const Size.square(alvoDeToque),
      shape: const StadiumBorder(),
    );
    // Com texto grande, a palavra tomaria o lugar do nome do local
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Semantics(
      container: true,
      button: true,
      label: _nome,
      onTap: aoTocar,
      excludeSemantics: true,
      child: Tooltip(
        message: _nome,
        child: grande
            ? TextButton(style: estilo, onPressed: aoTocar, child: icone)
            : TextButton.icon(
                style: estilo,
                onPressed: aoTocar,
                icon: icone,
                label: Text(tr('Explore', 'Explorar')),
              ),
      ),
    );
  }
}
