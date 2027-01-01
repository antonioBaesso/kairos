import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/lugares_do_perfil.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/application/surpreender.dart';
import 'package:kairos/features/assistente/data/assistente_servidor.dart';
import 'package:kairos/features/assistente/data/memoria_no_aparelho.dart';
import 'package:kairos/features/assistente/data/planejador_servidor.dart';
import 'package:kairos/features/assistente/domain/perfil.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/features/assistente/domain/surpresa.dart';
import 'package:kairos/features/assistente/presentation/botao_assistente.dart';
import 'package:kairos/features/assistente/presentation/fala_surpresa.dart';
import 'package:kairos/features/assistente/presentation/faixa_sugestao.dart';
import 'package:kairos/features/assistente/presentation/falas.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/configuracoes/data/preferencias_no_aparelho.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/favoritos/data/favoritos_no_aparelho.dart';
import 'package:kairos/features/favoritos/presentation/atalho_favoritos.dart';
import 'package:kairos/features/favoritos/presentation/botao_favorito.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/como_chegar.dart';
import 'package:kairos/features/mapa/application/escolhas.dart';
import 'package:kairos/features/mapa/application/pagina_externa.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/application/lugares_visiveis.dart';
import 'package:kairos/features/mapa/data/app_de_mapas_aparelho.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/data/localizacao_aparelho.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/data/lugares_dto.dart';
import 'package:kairos/features/mapa/data/lugares_servidor.dart';
import 'package:kairos/features/mapa/data/navegador_aparelho.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/botao_flutuante.dart';
import 'package:kairos/features/mapa/presentation/painel/acao_extra.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/atalho_extra.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/roteiros/application/enviar_ao_calendario.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/roteiros/data/calendario_do_sistema.dart';
import 'package:kairos/features/roteiros/data/roteiros_no_aparelho.dart';
import 'package:kairos/features/roteiros/presentation/agendar.dart';
import 'package:kairos/features/viagens/application/busca_destinos.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/data/viagens_no_aparelho.dart';
import 'package:kairos/features/viagens/presentation/guardar_em_viagem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'idioma_do_aparelho.dart';
import 'rotas.dart';
import 'tema/tema.dart';

List<Override> _aparelhoReal(Configuracao configuracao) => [
  servicoLocalizacaoProvider.overrideWith(
    (ref) => LocalizacaoAparelho(ref.watch(relogioProvider)),
  ),
  appDeMapasProvider.overrideWithValue(const AppDeMapasAparelho()),
  navegadorProvider.overrideWithValue(const NavegadorAparelho()),
  fotosProvider.overrideWithValue(abrirFoto),
  repositorioViagensProvider.overrideWith(
    (ref) => ViagensNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioFavoritosProvider.overrideWith(
    (ref) => FavoritosNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioRoteirosProvider.overrideWith(
    (ref) => RoteirosNoAparelho(SharedPreferencesAsync()),
  ),
  calendarioDoAparelhoProvider.overrideWith((ref) => CalendarioDoSistema()),
  repositorioPreferenciasProvider.overrideWith(
    (ref) => PreferenciasNoAparelho(SharedPreferencesAsync()),
  ),
  repositorioMemoriaProvider.overrideWith(
    (ref) => MemoriaNoAparelho(SharedPreferencesAsync()),
  ),
  if (configuracao.demo) ...[
    repositorioLugaresProvider.overrideWith(
      (ref) => LugaresDemonstracao(ref.watch(relogioProvider)),
    ),
    assistenteProvider.overrideWithValue(const RegrasLocais()),
    planejadorProvider.overrideWithValue(const SemPlanejador()),
  ] else if (configuracao.apiUrl case final api?) ...[
    repositorioLugaresProvider.overrideWith(
      (ref) => LugaresServidor(_cliente(ref), api),
    ),
    assistenteProvider.overrideWith(
      (ref) => AssistenteServidor(_cliente(ref), api),
    ),
    planejadorProvider.overrideWith(
      (ref) => PlanejadorServidor(_cliente(ref), api, lerLugar),
    ),
  ],
];

http.Client _cliente(Ref ref) {
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  return cliente;
}

/// O que o assistente precisa saber do mapa.
NoMapa _noMapa(Ref ref) {
  final (centro, cidade) = switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final centro, :final cidade) => (centro, cidade?.nome),
    _ => (null, null),
  };
  final dados = ref.watch(lugaresSugeridosProvider);
  return (
    centro: centro,
    cidade: cidade,
    lugares: dados?.lugares ?? const [],
    demonstracao: dados?.demonstracao ?? false,
  );
}

bool _demonstracao(Ref ref) =>
    ref.watch(configuracaoProvider).demo ||
    switch (ref.watch(lugaresNoMapaProvider)) {
      LugaresProntos(:final dados) => dados.demonstracao,
      _ => false,
    };

/// O que os roteiros marcados precisam saber do resto do app.
ContextoRoteiros _contextoRoteiros(Ref ref) => (
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: _demonstracao(ref),
  cidade: switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final cidade) => cidade,
    _ => null,
  },
  noMapa: ref.watch(lugaresSugeridosProvider)?.lugares ?? const [],
  gosto: (lugar) => Perfil.de(ref.read(memoriaProvider)).com(lugar)?.nota,
);

/// O que os favoritos precisam saber do resto do app.
ContextoFavoritos _contextoFavoritos(Ref ref) => (
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: _demonstracao(ref),
  centro: switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final centro) => centro,
    _ => null,
  },
);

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
  if (!ref.mounted) return null;
  return switch ((
    ref.read(meusFavoritosProvider),
    ref.read(minhasViagensProvider),
  )) {
    (FavoritosProntos(:final todos), ViagensProntas(:final viagens)) => [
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
  List<Override> Function(Configuracao) aparelho = _aparelhoReal,
}) => switch (configuracao) {
  Ok(:final valor) => ProviderScope(
    overrides: [
      configuracaoProvider.overrideWithValue(valor),
      repositorioCidadesProvider.overrideWithValue(const CidadesEmbutidas()),
      destinosProvider.overrideWithValue(const CidadesEmbutidas()),
      acaoNaFotoProvider.overrideWithValue(BotaoFavorito.new),
      atalhoExtraProvider.overrideWithValue(AtalhoFavoritos.new),
      acaoExtraProvider.overrideWithValue(
        (lugar, {required ficticio}) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RecadoFavorito(),
            BotaoGuardarEmViagem(lugar, ficticio: ficticio),
          ],
        ),
      ),
      contextoFavoritosProvider.overrideWith(_contextoFavoritos),
      contextoRoteirosProvider.overrideWith(_contextoRoteiros),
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
      noMapaProvider.overrideWith(_noMapa),
      lugaresDoGostoProvider.overrideWith(
        (ref) => ref.watch(lugaresDoPerfilProvider),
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
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final nova = adotarIdiomaDoAparelho();
    if (nova == _lingua) return;
    _lingua = nova;
    refazerTextos(context as Element);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
