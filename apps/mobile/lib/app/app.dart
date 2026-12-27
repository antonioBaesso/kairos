import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/data/localizacao_aparelho.dart';
import 'package:material_ui/material_ui.dart';

import 'rotas.dart';
import 'tema/tema.dart';

const _idioma = Locale('pt', 'BR');

List<Override> _aparelhoReal() => [
  servicoLocalizacaoProvider.overrideWith(
    (ref) => LocalizacaoAparelho(ref.watch(relogioProvider)),
  ),
];

/// Monta o app com as dependências, ou explica o que falta na configuração.
///
/// [aparelho] liga os contratos ao aparelho de verdade; os testes passam outros.
Widget raizDoApp(
  Result<Configuracao> configuracao, {
  List<Override> Function() aparelho = _aparelhoReal,
}) => switch (configuracao) {
  Ok(:final valor) => ProviderScope(
    overrides: [
      configuracaoProvider.overrideWithValue(valor),
      repositorioCidadesProvider.overrideWithValue(const CidadesEmbutidas()),
      ...aparelho(),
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

class KairosApp extends ConsumerWidget {
  const KairosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
