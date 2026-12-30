import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/folha.dart';
import 'package:kairos/core/widgets/icone.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/core/widgets/surgir.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/como_chegar.dart';
import '../../application/escolhas.dart';
import '../../application/local_atual.dart';
import '../../application/lugares_no_mapa.dart';
import '../../domain/horario.dart';
import '../../domain/lugares_proximos.dart';
import '../../domain/ponto_interesse.dart';
import '../bolhas/aparencia_categoria.dart';
import '../textos.dart';
import '../widgets/foto_lugar.dart';
import 'acao_extra.dart';
import 'cartao_programacao.dart';
import 'detalhes_do_lugar.dart';
import 'links_do_lugar.dart';

Future<void> abrirPainel(
  BuildContext context,
  PontoInteresse lugar, {
  bool ficticio = false,
}) => abrirFolha(
  context,
  nome: lugar.nome,
  child: PainelLugar(lugar, ficticio: ficticio),
);

/// Tudo o que se sabe do lugar. Acompanha as atualizações enquanto está aberto.
class PainelLugar extends ConsumerStatefulWidget {
  const PainelLugar(this.inicial, {this.ficticio = false, super.key});

  /// Como o lugar estava ao abrir.
  final PontoInteresse inicial;

  /// Se [inicial] é de demonstração. Vale até a fonte falar dele.
  final bool ficticio;

  @override
  ConsumerState<PainelLugar> createState() => _PainelLugarState();
}

class _PainelLugarState extends ConsumerState<PainelLugar> {
  late PontoInteresse _lugar = widget.inicial;

  /// De quando é [_lugar]. Se ele sair da lista, continua a hora em que foi
  /// visto pela última vez.
  LugaresProximos? _fonte;

  @override
  void initState() {
    super.initState();
    ref.read(aoEscolherProvider)(widget.inicial, Escolha.abriu);
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    final dados = switch (ref.watch(lugaresNoMapaProvider)) {
      LugaresProntos(:final dados) => dados,
      _ => null,
    };
    final atual = dados?.lugares.firstWhereOrNull((l) => l.id == _lugar.id);
    if (atual != null) {
      _lugar = atual;
      _fonte = dados;
    }
    final lugar = _lugar;
    final fonte = _fonte;
    final ficticio = fonte?.demonstracao ?? widget.ficticio;
    final centro = switch (ref.watch(localAtualProvider)) {
      LocalPronto(:final centro) => centro,
      _ => null,
    };
    // Com o mapa em volta do próprio lugar, a distância não diria nada
    final metros = centro == lugar.local
        ? null
        : centro?.distanciaAte(lugar.local);
    final agora = ref.watch(agoraProvider);
    final horario = lugar.horario;
    final detalhes = lugar.detalhes;
    final secundario = textos.bodyMedium?.copyWith(
      color: cores.textoSecundario,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Espacos.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(Cantos.foto),
                  child: SizedBox(
                    height: Tamanhos.alturaFoto,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FotoLugar(lugar, tamanhoIcone: Tamanhos.iconeGrande),
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(Espacos.sm),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomLeft,
                                    child: _Categoria(lugar.categoria),
                                  ),
                                ),
                                ?ref
                                    .watch(acaoNaFotoProvider)
                                    ?.call(lugar, ficticio: ficticio),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (lugar.creditoFoto case final credito?)
                  LinhaCreditoFoto(credito)
                else
                  const SizedBox(height: Espacos.md),
                SeloDemonstracao(dadosFicticios: ficticio),
                const SizedBox(height: Espacos.xs),
                Semantics(
                  header: true,
                  // Já é grande; crescendo mais, partiria palavras ao meio
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.5,
                    child: Text(lugar.nome, style: textos.headlineMedium),
                  ),
                ),
                if (metros != null) ...[
                  const SizedBox(height: Espacos.xxs),
                  Row(
                    children: [
                      Icone(
                        Icones.pin,
                        cor: cores.acao,
                        tamanho: Tamanhos.iconePequeno,
                      ),
                      const SizedBox(width: Espacos.xxs),
                      Expanded(
                        child: Text(
                          tr(
                            '${distanciaCurta(metros)} away',
                            'A ${distanciaCurta(metros)}',
                          ),
                          semanticsLabel: distanciaFalada(metros),
                          style: secundario,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: Espacos.md),
                Surgir(ordem: 0, child: _Situacao(horario, agora)),
                const SizedBox(height: Espacos.md),
                Surgir(ordem: 1, child: CartaoProgramacao(lugar, agora)),
                const SizedBox(height: Espacos.md),
                if (detalhes.resumo case final resumo?) ResumoDoLugar(resumo),
                if (detalhes.comodidades.isNotEmpty)
                  ComodidadesDoLugar(detalhes.comodidades),
                if (horario != null)
                  Surgir(
                    ordem: 2,
                    child: _Linha(
                      icone: Icones.relogio,
                      rotulo: tr("Today's hours", 'Horário de hoje'),
                      texto: horarioDeHoje(horario, agora),
                    ),
                  ),
                Surgir(
                  ordem: 3,
                  child: _Linha(
                    icone: Icones.pin,
                    rotulo: tr('Address', 'Endereço'),
                    texto:
                        lugar.endereco ??
                        tr('Address not provided', 'Endereço não informado'),
                  ),
                ),
                if (lugar.site case final site?)
                  Surgir(ordem: 4, child: LinhaSite(site)),
                ContatosDoLugar(detalhes),
                // Um lugar fictício não existe lá
                if (!ficticio) LinhaAvaliacoes(lugar),
                if (fonte != null)
                  Text(
                    tr(
                      'Updated at ${horaEscrita(fonte.atualizadoEm)}',
                      'Atualizado às ${horaEscrita(fonte.atualizadoEm)}',
                    ),
                    style: secundario,
                  ),
              ],
            ),
          ),
        ),
        _BotaoComoChegar(lugar, ficticio: ficticio),
      ],
    );
  }
}

class _Categoria extends StatelessWidget {
  const _Categoria(this.categoria);

  final Categoria categoria;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cores.painelItem,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espacos.sm,
          vertical: Espacos.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icone(
              categoria.icone,
              cor: cores.acao,
              tamanho: Tamanhos.iconePequeno,
            ),
            const SizedBox(width: Espacos.xxs),
            Flexible(
              child: Text(
                categoria.nome,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: cores.texto),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Situacao extends StatelessWidget {
  const _Situacao(this.horario, this.agora);

  final Horario? horario;
  final DateTime agora;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final aberto = horario?.situacaoEm(agora) is Aberto;
    final cor = aberto ? cores.sobreSelo : cores.acao;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: aberto ? cores.selo : cores.painelCartao,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Cantos.painel)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espacos.sm,
          vertical: Espacos.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icone(Icones.relogio, cor: cor, tamanho: Tamanhos.iconePequeno),
            const SizedBox(width: Espacos.xs),
            Flexible(
              child: Text(
                situacaoEscrita(horario, agora),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: cor, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({
    required this.icone,
    required this.rotulo,
    required this.texto,
  });

  final Icones icone;
  final String rotulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    final textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacos.md),
      child: MergeSemantics(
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
                  Text(texto, style: textos.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotaoComoChegar extends ConsumerWidget {
  const _BotaoComoChegar(this.lugar, {required this.ficticio});

  final PontoInteresse lugar;
  final bool ficticio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final falha = ref.watch(comoChegarProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Espacos.md,
        Espacos.xs,
        Espacos.md,
        Espacos.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (falha != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Espacos.xs),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  falha.mensagem,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () =>
                  ref.read(comoChegarProvider.notifier).abrir(lugar),
              child: Text(tr('Directions', 'Como chegar')),
            ),
          ),
          ?ref.watch(acaoExtraProvider)?.call(lugar, ficticio: ficticio),
        ],
      ),
    );
  }
}
