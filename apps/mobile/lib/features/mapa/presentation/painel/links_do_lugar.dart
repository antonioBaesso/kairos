import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/busca_cidades.dart';
import '../../application/pagina_externa.dart';
import '../../domain/avaliacoes.dart';
import '../../domain/ponto_interesse.dart';

/// Autor e licença da foto. O toque abre a página em que ela foi publicada.
class LinhaCreditoFoto extends StatelessWidget {
  const LinhaCreditoFoto(this.credito, {super.key});

  final CreditoFoto credito;

  @override
  Widget build(BuildContext context) => _Link(
    pagina: credito.pagina,
    child: Text(
      [
        tr(
          'Photo: ${credito.autor ?? 'author not provided'}',
          'Foto: ${credito.autor ?? 'autor não informado'}',
        ),
        // O servidor chama assim a foto que não tem licença livre
        credito.licenca == 'Site oficial'
            ? tr('Official website', credito.licenca)
            : credito.licenca,
        if (credito.pagina.host.endsWith('.wikimedia.org')) 'Wikimedia Commons',
      ].join(' · '),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: CoresApp.of(context).textoSecundario),
    ),
  );
}

/// De onde veio um texto. O toque abre a página.
class LinkDeOrigem extends StatelessWidget {
  const LinkDeOrigem(this.texto, {required this.pagina, super.key});

  final String texto;
  final Uri pagina;

  @override
  Widget build(BuildContext context) => _Link(
    pagina: pagina,
    child: Text(
      texto,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: CoresApp.of(context).textoSecundario),
    ),
  );
}

/// Endereço do site do lugar, que abre no navegador.
class LinhaSite extends StatelessWidget {
  const LinhaSite(this.site, {super.key});

  final Uri site;

  @override
  Widget build(BuildContext context) => LinhaContato(
    icone: Icones.globo,
    rotulo: tr('Website', 'Site'),
    texto: site.host.replaceFirst(RegExp(r'^www\.'), ''),
    destino: site,
  );
}

/// Um jeito de falar com o lugar, que abre fora do app.
class LinhaContato extends StatelessWidget {
  const LinhaContato({
    required this.icone,
    required this.rotulo,
    required this.texto,
    required this.destino,
    super.key,
  });

  final Icones icone;
  final String rotulo;
  final String texto;
  final Uri destino;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.md),
      child: _Link(
        pagina: destino,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icone(icone, cor: cores.acao),
            const SizedBox(width: Espacos.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rotulo,
                    style: textos.labelSmall?.copyWith(
                      color: cores.textoSecundario,
                    ),
                  ),
                  Text(
                    texto,
                    style: textos.bodyMedium?.copyWith(
                      color: cores.acao,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Leva às avaliações do Google, que o app não pode copiar.
class LinhaAvaliacoes extends ConsumerWidget {
  const LinhaAvaliacoes(this.lugar, {super.key});

  final PontoInteresse lugar;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Link(
    pagina: paginaDeAvaliacoes(
      lugar,
      ref.watch(repositorioCidadesProvider).buscar(''),
    ),
    child: Text(
      tr('See reviews on Google Maps', 'Ver avaliações no Google Maps'),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: CoresApp.of(context).acao,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _Link extends ConsumerWidget {
  const _Link({required this.pagina, required this.child});

  final Uri pagina;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falha = ref.watch(paginaExternaProvider(pagina));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          link: true,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(alvoDeToque, alvoDeToque),
              alignment: Alignment.centerLeft,
            ),
            onPressed: ref.read(paginaExternaProvider(pagina).notifier).abrir,
            child: child,
          ),
        ),
        if (falha != null)
          Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              falha.mensagem,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
      ],
    );
  }
}
