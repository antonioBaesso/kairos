import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/como_chegar.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/data/app_de_mapas_aparelho.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/data/fotos.dart';
import 'package:kairos/features/mapa/data/localizacao_aparelho.dart';
import 'package:kairos/features/mapa/data/lugares_demonstracao.dart';
import 'package:kairos/features/mapa/data/lugares_servidor.dart';
import 'package:kairos/features/mapa/presentation/painel/acao_extra.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:kairos/features/viagens/application/busca_destinos.dart';
import 'package:kairos/features/viagens/application/minhas_viagens.dart';
import 'package:kairos/features/viagens/data/viagens_no_aparelho.dart';
import 'package:kairos/features/viagens/presentation/guardar_em_viagem.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rotas.dart';
import 'tema/tema.dart';

const _idioma = Locale('pt', 'BR');

List<Override> _aparelhoReal(Configuracao configuracao) => [
  servicoLocalizacaoProvider.overrideWith(
    (ref) => LocalizacaoAparelho(ref.watch(relogioProvider)),
  ),
  appDeMapasProvider.overrideWithValue(const AppDeMapasAparelho()),
  fotosProvider.overrideWithValue(abrirFoto),
  repositorioViagensProvider.overrideWith(
    (ref) => ViagensNoAparelho(SharedPreferencesAsync()),
  ),
  if (configuracao.demo)
    repositorioLugaresProvider.overrideWith(
      (ref) => LugaresDemonstracao(ref.watch(relogioProvider)),
    )
  else if (configuracao.apiUrl case final api?)
    repositorioLugaresProvider.overrideWith((ref) {
      final cliente = http.Client();
      ref.onDispose(cliente.close);
      return LugaresServidor(cliente, api);
    }),
];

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
      acaoExtraProvider.overrideWithValue(BotaoGuardarEmViagem.new),
      ...aparelho(valor),
    ],
    child: const KairosApp(),
  ),
  Erro(:final falha) => MaterialApp(
    title: 'Kairos',
    debugShowCheckedModeBanner: false,
    theme: temaClaro,
    darkTheme: temaEscuro,
    locale: _idioma,
    supportedLocales: const [_idioma],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: SafeArea(
        child: Aviso(
          icone: Icons.settings_outlined,
          titulo: 'Configuração inválida',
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

class _KairosAppState extends ConsumerState<KairosApp> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    final visivel = ref.read(appVisivelProvider.notifier);
    _ciclo = AppLifecycleListener(
      onShow: visivel.apareceu,
      onHide: visivel.sumiu,
    );
  }

  @override
  void dispose() {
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
      locale: _idioma,
      supportedLocales: const [_idioma],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(rotasProvider),
    );
  }
}
