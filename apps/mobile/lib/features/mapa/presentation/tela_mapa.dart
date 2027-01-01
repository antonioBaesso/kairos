import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/core/caminhos.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/medida.dart';
import 'package:material_ui/material_ui.dart';

import '../application/escolhas.dart';
import '../application/local_atual.dart';
import '../application/lugares_visiveis.dart';
import '../application/pesquisa.dart';
import '../domain/cidade.dart';
import '../domain/coordenada.dart';
import 'bolhas/camada_bolhas.dart';
import 'painel/lista_lugares.dart';
import 'painel/painel_lugar.dart';
import 'botao_flutuante.dart';
import 'pesquisa/painel_pesquisa.dart';
import 'pesquisa/voltar_para_onde_estou.dart';
import 'widgets/cabecalho_mapa.dart';
import 'widgets/mapa_base.dart';
import 'widgets/recado_lugares.dart';
import 'widgets/sem_localizacao.dart';

/// Tela inicial: o mapa em volta da pessoa ou da cidade escolhida.
class TelaMapa extends ConsumerStatefulWidget {
  const TelaMapa({super.key});

  @override
  ConsumerState<TelaMapa> createState() => _TelaMapaState();
}

class _TelaMapaState extends ConsumerState<TelaMapa> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(
      onResume: ref.read(localAtualProvider.notifier).conferirAjustes,
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(localAtualProvider);
    return Scaffold(
      // Sobre o mapa, só a barra de pesquisa sobe com o teclado
      resizeToAvoidBottomInset: estado is! LocalPronto,
      body: switch (estado) {
        LocalPronto(:final centro, :final cidade, :final falha) => _Mapa(
          centro: centro,
          cidade: cidade,
          emDia: falha == null,
        ),
        LocalProcurando() => _ComCabecalho(
          local: tr('Finding your location…', 'Procurando sua localização…'),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    semanticsLabel: tr(
                      'Finding your location',
                      'Procurando sua localização',
                    ),
                  ),
                  const SizedBox(height: Espacos.lg),
                  TextButton(
                    onPressed: ref
                        .read(localAtualProvider.notifier)
                        .preferirCidade,
                    child: Text(tr('Choose a city', 'Escolher uma cidade')),
                  ),
                ],
              ),
            ),
          ),
        ),
        LocalExplicarPermissao() => _ComCabecalho(
          local: tr('No location', 'Sem localização'),
          child: ExplicacaoPermissao(),
        ),
        LocalEscolherCidade(:final falha) => _ComCabecalho(
          local: tr('No location', 'Sem localização'),
          child: SemLocalizacao(falha: falha),
        ),
      },
    );
  }
}

class _Mapa extends ConsumerStatefulWidget {
  const _Mapa({
    required this.centro,
    required this.cidade,
    required this.emDia,
  });

  final Coordenada centro;
  final Cidade? cidade;

  /// Falso quando [centro] é a última posição conhecida, não a atual.
  final bool emDia;

  @override
  ConsumerState<_Mapa> createState() => _MapaState();
}

class _MapaState extends ConsumerState<_Mapa> {
  static const _alturaMinima = 480;

  /// Em altura menor que esta, com texto a 100%, a volta para onde a pessoa
  /// está vai como ícone para o cabeçalho.
  static const _alturaDaVolta = 400;

  /// Em altura menor que esta, com texto a 100%, a barra de sugestão tiraria
  /// o lugar das bolhas.
  static const _alturaDaFaixa = 640;

  double _alturaCabecalho = 0;
  double _alturaCreditos = 0;
  double _alturaRecado = 0;
  double _alturaPesquisa = 0;
  double _alturaFaixa = 0;

  @override
  Widget build(BuildContext context) {
    final dados = ref.watch(lugaresSugeridosProvider);
    final teclado = MediaQuery.viewInsetsOf(context).bottom;
    final tela = MediaQuery.sizeOf(context);
    // Com a tela deitada, a pesquisa embaixo não deixaria espaço para o mapa
    final aoLado = tela.height < _alturaMinima && tela.width > tela.height;
    final recortes = MediaQuery.paddingOf(context);
    final larguraPesquisa = aoLado
        ? tela.width * 0.4 + recortes.left
        : tela.width;
    // Entre o cabeçalho e o teclado, deitada, só cabe uma linha
    final emLinha = aoLado && teclado > 0;
    // Com texto grande em tela pequena, a busca passa por cima do cabeçalho:
    // sem isso não sobraria onde escrever
    final escala = MediaQuery.textScalerOf(context).scale(1);
    final acimaDoTeclado = tela.height - teclado;
    final emOutraCidade = widget.cidade != null;
    final voltaNoCabecalho = aoLado || acimaDoTeclado / escala < _alturaDaVolta;
    final encontrados = ref.watch(encontradosProvider);
    final alturaPesquisa = math.min(
      acimaDoTeclado,
      math.max(
        acimaDoTeclado - _alturaCabecalho,
        // Deitada, o campo sozinho pede menos do que um resultado inteiro
        switch ((emLinha, encontrados)) {
                  (true, null) => 60,
                  (true, _) => 96,
                  _ => 100,
                } *
                escala +
            Espacos.lg,
      ),
    );
    // Durante a pesquisa sobra pouco mapa, e ele fica para as bolhas
    final botao = teclado > 0 || encontrados != null
        ? null
        : ref.watch(botaoFlutuanteProvider);
    // Um recado, como o de sem conexão, importa mais, e os dois não cabem
    final faixa =
        botao == null ||
            RecadoLugares.de(ref) != null ||
            tela.height / escala < _alturaDaFaixa
        ? null
        : ref.watch(faixaFlutuanteProvider);
    // O teclado cobre o mapa sem empurrá-lo
    final margens = EdgeInsets.only(
      left: aoLado ? larguraPesquisa : 0,
      top: _alturaCabecalho,
      bottom: aoLado
          ? MediaQuery.viewPaddingOf(context).bottom
          // Com o teclado, a pesquisa deixa de reservar a borda de baixo
          : _alturaPesquisa +
                (teclado > 0 ? MediaQuery.viewPaddingOf(context).bottom : 0),
    );
    final sobreCreditos = margens.bottom + _alturaCreditos;
    final cantoDoBotao = Rect.fromLTWH(
      tela.width - recortes.right - Espacos.md - Tamanhos.botaoFlutuante,
      tela.height - sobreCreditos - Espacos.xs - Tamanhos.botaoFlutuante,
      Tamanhos.botaoFlutuante,
      Tamanhos.botaoFlutuante,
    );
    final sobreFaixa =
        sobreCreditos +
        (faixa != null && _alturaFaixa > 0 ? _alturaFaixa + Espacos.xs : 0);
    return Stack(
      children: [
        Positioned.fill(
          child: MapaBase(
            centro: widget.centro,
            rotuloCentro: widget.cidade?.nome ?? tr('You', 'Você'),
            margens: margens,
            aoMedirCreditos: (altura) =>
                setState(() => _alturaCreditos = altura),
            creditos: dados?.atribuicoes ?? const [],
            camadas: [
              if (dados != null)
                CamadaBolhas(
                  lugares: encontrados ?? dados.lugares,
                  centro: widget.centro,
                  doGosto: ref.watch(lugaresDoGostoProvider),
                  favoritos: ref.watch(lugaresFavoritosProvider),
                  agora: ref.watch(agoraProvider),
                  aoTocar: (lugar) => abrirPainel(context, lugar),
                  aoTocarGrupo: (lugares) => abrirLista(context, lugares),
                  botao: botao == null ? null : cantoDoBotao,
                  // O crédito do mapa e o recado ficam embaixo das bolhas
                  margens:
                      margens +
                      EdgeInsets.only(
                        bottom:
                            sobreFaixa -
                            margens.bottom +
                            Espacos.xs +
                            (_alturaRecado > 0
                                ? _alturaRecado + Espacos.xs
                                : 0),
                      ),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaCabecalho = altura),
            child: CabecalhoMapa(
              local:
                  widget.cidade?.nomeCompleto ??
                  (widget.emDia
                      ? tr('Near you', 'Perto de você')
                      : tr('Your last position', 'Sua última posição')),
              atualizadoEm: dados?.atualizadoEm,
              dadosFicticios: dados?.demonstracao ?? false,
              volta: emOutraCidade && voltaNoCabecalho
                  ? const VoltarParaOndeEstou(soIcone: true)
                  : null,
              aoConfigurar: () => context.push(Caminhos.configuracoes),
              aoExplorar: () => context.push(Caminhos.explorar),
            ),
          ),
        ),
        Positioned(
          left: margens.left + Espacos.md,
          right:
              Espacos.md +
              recortes.right +
              (botao == null ? 0 : Tamanhos.botaoFlutuante + Espacos.sm),
          bottom: sobreFaixa + Espacos.md + teclado,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaRecado = altura),
            child: Center(
              heightFactor: 1,
              // Em linha, o recado aparece dentro da pesquisa
              child: emLinha ? null : const RecadoLugares(),
            ),
          ),
        ),
        Positioned(
          left: margens.left + Espacos.md,
          right: tela.width - cantoDoBotao.left + Espacos.xs,
          bottom: sobreCreditos + Espacos.xs,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaFaixa = altura),
            child: faixa ?? const SizedBox.shrink(),
          ),
        ),
        // Sempre presente: tirá-lo daqui trocaria o estado da pesquisa
        Positioned.fromRect(
          rect: cantoDoBotao,
          child: botao ?? const SizedBox.shrink(),
        ),
        Positioned(
          left: 0,
          width: emLinha ? tela.width : larguraPesquisa,
          bottom: teclado,
          child: Medida(
            aoMudar: (altura) => setState(() => _alturaPesquisa = altura),
            child: MediaQuery.removePadding(
              context: context,
              removeRight: aoLado && !emLinha,
              child: PainelPesquisa(
                alturaMaxima: alturaPesquisa,
                lista: emLinha ? Axis.horizontal : Axis.vertical,
                comVolta: emOutraCidade && !voltaNoCabecalho,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ComCabecalho extends StatelessWidget {
  const _ComCabecalho({required this.local, required this.child});

  final String local;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CabecalhoMapa(local: local),
      Expanded(child: SafeArea(top: false, child: child)),
    ],
  );
}
