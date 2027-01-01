import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kairos/app/conta_nos_comentarios.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/core/widgets/botao_de_voz.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/lugares_do_perfil.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/application/surpreender.dart';
import 'package:kairos/features/assistente/domain/surpresa.dart';
import 'package:kairos/features/assistente/presentation/botao_assistente.dart';
import 'package:kairos/features/assistente/presentation/fala_surpresa.dart';
import 'package:kairos/features/assistente/presentation/faixa_sugestao.dart';
import 'package:kairos/features/assistente/presentation/falas.dart';
import 'package:kairos/features/assistente/presentation/transporte_na_cidade.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/presentation/escrever_comentario.dart';
import 'package:kairos/features/comentarios/presentation/levar_comentarios.dart';
import 'package:kairos/features/comentarios/presentation/secao_comentarios.dart';
import 'package:kairos/features/conta/application/convite.dart';
import 'package:kairos/features/conta/application/excluir_conta.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/presentation/confirmar_email.dart';
import 'package:kairos/features/conta/presentation/tela_conta.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/configuracoes/presentation/tela_configuracoes.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/favoritos/presentation/atalho_favoritos.dart';
import 'package:kairos/features/favoritos/presentation/botao_favorito.dart';
import 'package:kairos/features/lembretes/application/lembretes.dart';
import 'package:kairos/features/lembretes/presentation/aviso_do_roteiro.dart';
import 'package:kairos/features/lembretes/presentation/escolha_lembretes.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/escolhas.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/application/lugares_visiveis.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/botao_flutuante.dart';
import 'package:kairos/features/mapa/presentation/painel/acao_extra.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/atalho_extra.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/roteiros/presentation/agendar.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:kairos/features/viagens/application/busca_destinos.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/presentation/guardar_em_viagem.dart';
import 'package:kairos/features/visitados/application/meus_visitados.dart';
import 'package:kairos/features/visitados/presentation/botao_ja_fui.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:kairos/features/voz/presentation/botao_falar.dart';
import 'package:kairos/features/widget_inicial/application/manter_widget.dart';
import 'package:kairos/features/widget_inicial/domain/resumo.dart';
import 'package:material_ui/material_ui.dart';

import 'aparelho.dart';
import 'contextos.dart';
import 'idioma_do_aparelho.dart';
import 'rotas.dart';
import 'tema/tema.dart';

/// Espera a leitura: logo que o app abre, ainda não se sabe quais são.
Future<List<String>?> _favoritos(Ref ref) async {
  await ref.read(meusFavoritosProvider.notifier).pronto();
  return ref.mounted
      ? ref.read(favoritosVisiveisProvider)?.map((f) => f.ponto.id).toList()
      : null;
}

/// Todos, até os escondidos: eles só servem para não virar novidade.
Future<List<PontoInteresse>?> _guardados(Ref ref) async {
  await ref.read(meusFavoritosProvider.notifier).pronto();
  await ref.read(minhasViagensProvider.notifier).pronto();
  await ref.read(meusVisitadosProvider.notifier).pronto();
  if (!ref.mounted) return null;
  return switch ((
    ref.read(meusFavoritosProvider),
    ref.read(minhasViagensProvider),
    ref.read(meusVisitadosProvider),
  )) {
    (
      FavoritosProntos(:final todos),
      ViagensProntas(:final viagens),
      VisitadosProntos(:final todas),
    ) =>
      [
        for (final v in todas) v.ponto,
        for (final f in todos) f.ponto,
        for (final v in viagens)
          for (final l in v.lugares) l.ponto,
      ],
    _ => null,
  };
}

Future<Result<List<PontoInteresse>>> _maisLonge(
  Ref ref,
  Coordenada centro,
  int km,
  int alemDe,
) async {
  final achou = await ref
      .read(repositorioLugaresProvider)
      .buscar(
        centro,
        metros: km * 1000,
        alemDe: alemDe == 0 ? null : alemDe * 1000,
      );
  return switch (achou) {
    Erro(:final falha) => Erro(falha),
    // Fictício e real não se misturam
    Ok(:final valor)
        when valor.demonstracao != ref.read(noMapaProvider).demonstracao =>
      Erro(
        FalhaLugares(
          tr(
            'The places service is down right now.',
            'O serviço de lugares está fora do ar agora.',
          ),
        ),
      ),
    Ok(:final valor) => Ok([
      ...valor.lugares.where(ref.read(filtroLugaresProvider).sugere),
    ]),
  };
}

/// Monta o app com as dependências, ou explica o que falta na configuração.
///
/// [aparelho] liga os contratos ao aparelho e à rede; os testes passam outros.
Widget raizDoApp(
  Result<Configuracao> configuracao, {
  List<Override> Function(Configuracao) aparelho = aparelhoReal,
}) => switch (configuracao) {
  Ok(:final valor) => ProviderScope(
    overrides: [
      configuracaoProvider.overrideWithValue(valor),
      repositorioCidadesProvider.overrideWithValue(const CidadesEmbutidas()),
      destinosProvider.overrideWithValue(const CidadesEmbutidas()),
      acaoNaFotoProvider.overrideWithValue(BotaoFavorito.new),
      atalhoExtraProvider.overrideWithValue(AtalhoFavoritos.new),
      vozNaBuscaProvider.overrideWithValue(
        (aoOuvir) => BotaoFalar(uso: UsoDaVoz.busca, aoOuvir: aoOuvir),
      ),
      vozNaMensagemProvider.overrideWithValue(
        (aoOuvir) => BotaoFalar(uso: UsoDaVoz.mensagem, aoOuvir: aoOuvir),
      ),
      acaoExtraProvider.overrideWithValue(
        (lugar, {required ficticio}) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RecadoFavorito(),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                BotaoGuardarEmViagem(lugar, ficticio: ficticio),
                BotaoJaFui(lugar, ficticio: ficticio),
              ],
            ),
          ],
        ),
      ),
      secaoExtraProvider.overrideWithValue(
        (lugar, {required ficticio}) =>
            // Na demonstração, nem o que se diz de um lugar real é público
            SecaoComentarios(lugar, ficticio: ficticio || valor.demo),
      ),
      faltaConfirmarEmailProvider.overrideWith(
        (ref) => ref.watch(minhaContaProvider.notifier).faltaConfirmar,
      ),
      apagarNoServidorProvider.overrideWith(
        (ref) =>
            () => ref
                .read(repositorioComentariosProvider(false))
                .apagarOsDaConta(),
      ),
      momentoDoConviteProvider.overrideWith(
        // Antes do mapa, a pessoa ainda decide se dá a localização
        (ref) => !valor.demo && ref.watch(localAtualProvider) is LocalPronto,
      ),
      extrasDaContaProvider.overrideWithValue(const LevarOsComentarios()),
      ajudaDoEmailProvider.overrideWithValue(const ReenviarConfirmacao()),
      filtroDosComentariosProvider.overrideWith(
        (ref) => ref.watch(preferenciasProvider),
      ),
      filtroDasViagensProvider.overrideWith(
        (ref) => ref.watch(preferenciasProvider),
      ),
      contextoFavoritosProvider.overrideWith(contextoFavoritos),
      contextoVisitadosProvider.overrideWith(contextoVisitados),
      contextoRoteirosProvider.overrideWith(contextoRoteiros),
      contextoDoWidgetProvider.overrideWith(contextoDoWidget),
      contextoDosLembretesProvider.overrideWith(contextoDosLembretes),
      escolhaDoAssistenteProvider.overrideWithValue(
        const EscolhaTransportePorCidade(),
      ),
      cidadeDoTransporteProvider.overrideWith(cidadeDoTransporte),
      escolhaExtraProvider.overrideWithValue(const EscolhaLembretes()),
      avisoNoRoteiroProvider.overrideWithValue(AvisoDoRoteiro.new),
      aoAgendarProvider.overrideWith(
        (ref) => ref.watch(lembretesProvider.notifier).agendouRoteiro,
      ),
      lugaresPertoProvider.overrideWith(
        (ref) => ref.watch(repositorioLugaresProvider).buscar,
      ),
      acaoDoRoteiroProvider.overrideWithValue(BotaoAgendar.new),
      botaoFlutuanteProvider.overrideWithValue(const BotaoAssistente()),
      faixaFlutuanteProvider.overrideWithValue(const FaixaSugestao()),
      abrirLugarProvider.overrideWithValue(abrirPainel),
      aoEscolherProvider.overrideWith(
        (ref) =>
            (lugar, escolha) => ref
                .read(memoriaProvider.notifier)
                .escolheuLugar(lugar, switch (escolha) {
                  Escolha.abriu => 1,
                  Escolha.foiAte => 3,
                }),
      ),
      aoGuardarProvider.overrideWith(
        (ref) =>
            (lugar) =>
                ref.read(memoriaProvider.notifier).escolheuLugar(lugar, 3),
      ),
      noMapaProvider.overrideWith(noMapa),
      lugaresDoGostoProvider.overrideWith(
        (ref) => ref.watch(lugaresDoPerfilProvider),
      ),
      lugaresFavoritosProvider.overrideWith(
        (ref) => ref.watch(idsFavoritosProvider),
      ),
      filtroLugaresProvider.overrideWith(
        (ref) => ref.watch(preferenciasProvider),
      ),
      favoritosDaPessoaProvider.overrideWith(
        (ref) =>
            () => _favoritos(ref),
      ),
      favoritosNosRoteirosProvider.overrideWith(
        (ref) =>
            () async => (await _favoritos(ref))?.toSet(),
      ),
      adultosLigadosProvider.overrideWith(
        (ref) => ref.watch(preferenciasProvider).adultos,
      ),
      itemDoLugarProvider.overrideWithValue(ItemLugar.new),
      itemDaSurpresaProvider.overrideWithValue(
        (lugar) => ItemLugar(lugar, aprende: false),
      ),
      lugaresGuardadosProvider.overrideWith(
        (ref) =>
            () => _guardados(ref),
      ),
      buscaMaisLongeProvider.overrideWith(
        (ref) =>
            (centro, km, {alemDe = 0}) => _maisLonge(ref, centro, km, alemDe),
      ),
      novidadeNosRoteirosProvider.overrideWith(
        (ref) => () async {
          final guardados = await _guardados(ref);
          if (guardados == null) return null;
          return Conhecidos(
            guardados: guardados,
            jaSugeridos: const {},
            memoria: await ref.read(memoriaProvider.notifier).pronta(),
          ).surpreende;
        },
      ),
      aoAgendarSurpresaProvider.overrideWith(
        (ref) => (lugares) {
          for (final l in lugares) {
            ref.read(memoriaProvider.notifier).escolheuLugar(l, 3);
          }
        },
      ),
      ...aparelho(valor),
    ],
    child: const KairosApp(),
  ),
  Erro(:final falha) => MaterialApp(
    title: 'Kairos',
    debugShowCheckedModeBanner: false,
    theme: temaClaro,
    darkTheme: temaEscuro,
    locale: adotarIdiomaDoAparelho(),
    supportedLocales: linguasDoApp,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: SafeArea(
        child: Aviso(
          icone: Icons.settings_outlined,
          titulo: tr('Invalid configuration', 'Configuração inválida'),
          texto: falha.mensagem,
        ),
      ),
    ),
  ),
};

class KairosApp extends ConsumerStatefulWidget {
  const KairosApp({super.key});

  @override
  ConsumerState<KairosApp> createState() => _KairosAppState();
}

class _KairosAppState extends ConsumerState<KairosApp>
    with WidgetsBindingObserver {
  late final AppLifecycleListener _ciclo;
  late final List<StreamSubscription<String>> _toques;
  Locale _lingua = adotarIdiomaDoAparelho();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final visivel = ref.read(appVisivelProvider.notifier);
    _ciclo = AppLifecycleListener(
      onShow: visivel.apareceu,
      onHide: visivel.sumiu,
    );
    // Lê a sessão na abertura, e não só quando alguém precisar dela
    ref.listenManual(trocaDeContaProvider, (_, _) {});
    final tela = ref.read(telaInicialProvider);
    final avisos = ref.read(notificadorProvider);
    _toques = [
      tela.toques.listen(_abrirDeFora),
      avisos.toques.listen(_abrirDeFora),
    ];
    tela.abertura().then(_abrirDeFora);
    avisos.abertura().then(_abrirDeFora);
  }

  /// Um toque no widget ou numa notificação.
  void _abrirDeFora(String? caminho) {
    final destino = destinoDoWidget(caminho);
    if (destino != null && mounted) {
      abrirDeFora(ref.read(rotasProvider), destino);
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final nova = adotarIdiomaDoAparelho();
    if (nova == _lingua) return;
    _lingua = nova;
    refazerTextos(context as Element);
    ref.read(manterWidgetProvider.notifier).atualizar();
    ref.read(manterLembretesProvider.notifier).atualizar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ciclo.dispose();
    for (final t in _toques) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(manterWidgetProvider);
    ref.watch(manterLembretesProvider);
    return MaterialApp.router(
      title: 'Kairos',
      debugShowCheckedModeBanner: false,
      theme: temaClaro,
      darkTheme: temaEscuro,
      locale: _lingua,
      supportedLocales: linguasDoApp,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(rotasProvider),
    );
  }
}
