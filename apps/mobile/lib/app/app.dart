import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/aviso.dart';
import 'package:material_ui/material_ui.dart';

import 'rotas.dart';
import 'tema/tema.dart';

const _idioma = Locale('pt', 'BR');

/// Monta o app com as dependências, ou explica o que falta na configuração.
Widget raizDoApp(Result<Configuracao> configuracao) => switch (configuracao) {
  Ok(:final valor) => ProviderScope(
    overrides: [configuracaoProvider.overrideWithValue(valor)],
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
