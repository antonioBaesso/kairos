import 'package:kairos/core/idioma.dart';
import 'package:riverpod/riverpod.dart';

import 'result.dart';

/// Onde ficam as contas. Nada aqui é segredo: qualquer app do Firebase leva
/// estes valores dentro dele.
final class ContaNoFirebase {
  const ContaNoFirebase({
    required this.projeto,
    required this.chave,
    required this.app,
  });

  final String projeto;
  final String chave;
  final String app;
}

/// Valores definidos na compilação com `--dart-define`.
final class Configuracao {
  const Configuracao._({
    required this.demo,
    required this.apiUrl,
    required this.tileUrl,
    required this.conta,
  });

  static const tileUrlPadrao = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final bool demo;

  /// Endereço do servidor. Só pode faltar na demonstração.
  final Uri? apiUrl;

  /// Modelo do endereço das imagens do mapa, com `{z}`, `{x}` e `{y}`.
  final String tileUrl;

  /// Nula sem provedor e na demonstração: o app funciona sem contas.
  final ContaNoFirebase? conta;

  static Result<Configuracao> doAmbiente() {
    // bool.fromEnvironment trocaria um valor errado pelo padrão, sem avisar
    const demo = String.fromEnvironment('DEMO', defaultValue: 'true');
    if (demo != 'true' && demo != 'false') {
      return Erro(
        FalhaConfiguracao(
          tr('DEMO must be true or false.', 'DEMO precisa ser true ou false.'),
        ),
      );
    }
    return validar(
      demo: demo == 'true',
      apiUrl: const String.fromEnvironment('API_URL'),
      tileUrl: const String.fromEnvironment(
        'TILE_URL',
        defaultValue: tileUrlPadrao,
      ),
      provedorDaConta: const String.fromEnvironment('AUTH_PROVEDOR'),
      firebase: const ContaNoFirebase(
        projeto: String.fromEnvironment('FIREBASE_PROJECT_ID'),
        chave: String.fromEnvironment('FIREBASE_API_KEY'),
        app: String.fromEnvironment('FIREBASE_APP_ID'),
      ),
    );
  }

  static Result<Configuracao> validar({
    required bool demo,
    required String apiUrl,
    required String tileUrl,
    String provedorDaConta = '',
    ContaNoFirebase? firebase,
  }) {
    if (apiUrl.isEmpty && !demo) {
      return Erro(
        FalhaConfiguracao(
          tr(
            'Set API_URL to use the app with DEMO=false.',
            'Informe API_URL para usar o app com DEMO=false.',
          ),
        ),
      );
    }
    if (apiUrl.isNotEmpty && !_enderecoDoServidor(apiUrl)) {
      return Erro(
        FalhaConfiguracao(
          tr(
            'API_URL must be a full http or https address, without "?" or "#".',
            'API_URL precisa ser um endereço http ou https completo, '
                'sem "?" nem "#".',
          ),
        ),
      );
    }
    if (!_enderecoDoMapa(tileUrl)) {
      return Erro(
        FalhaConfiguracao(
          tr(
            'TILE_URL must be an http or https address with {z}, {x} and {y}. Besides those, only {s}, {r} and {d} are accepted.',
            'TILE_URL precisa ser um endereço http ou https com {z}, {x} e {y}. '
                'Além deles, só {s}, {r} e {d} são aceitos.',
          ),
        ),
      );
    }
    final comConta = provedorDaConta.isNotEmpty && !demo;
    if (comConta && provedorDaConta != 'firebase') {
      return Erro(
        FalhaConfiguracao(
          tr(
            'AUTH_PROVEDOR must be firebase or empty.',
            'AUTH_PROVEDOR precisa ser firebase ou vazio.',
          ),
        ),
      );
    }
    if (comConta && !_firebaseCompleto(firebase)) {
      return Erro(
        FalhaConfiguracao(
          tr(
            'With AUTH_PROVEDOR=firebase, set FIREBASE_PROJECT_ID, FIREBASE_API_KEY and FIREBASE_APP_ID, as in 1:123:android:abc.',
            'Com AUTH_PROVEDOR=firebase, informe FIREBASE_PROJECT_ID, '
                'FIREBASE_API_KEY e FIREBASE_APP_ID, como 1:123:android:abc.',
          ),
        ),
      );
    }
    return Ok(
      Configuracao._(
        demo: demo,
        apiUrl: apiUrl.isEmpty ? null : Uri.parse(apiUrl),
        tileUrl: tileUrl,
        conta: comConta ? firebase : null,
      ),
    );
  }

  static bool _firebaseCompleto(ContaNoFirebase? f) =>
      f != null &&
      f.projeto.isNotEmpty &&
      f.chave.isNotEmpty &&
      RegExp(r'^\d+:\d+:[a-z]+:\w+$').hasMatch(f.app);

  static bool _enderecoDoServidor(String texto) =>
      _enderecoWeb(texto) && !texto.contains(RegExp('[?#]'));

  static bool _enderecoDoMapa(String texto) {
    final marcadores = {
      for (final m in RegExp('{([^{}]*)}').allMatches(texto)) m[1],
    };
    return marcadores.containsAll(const ['z', 'x', 'y']) &&
        // Os que o flutter_map preenche; com outro, nenhuma imagem carrega
        const {'z', 'x', 'y', 's', 'r', 'd'}.containsAll(marcadores) &&
        _enderecoWeb(texto);
  }

  static bool _enderecoWeb(String texto) {
    final uri = Uri.tryParse(texto);
    return uri != null &&
        !texto.contains(RegExp(r'\s')) &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.isNotEmpty &&
        uri.port > 0 &&
        uri.port <= 65535;
  }
}

/// Preenchido na abertura do app, com a configuração já validada.
final configuracaoProvider = Provider<Configuracao>(
  (ref) => throw StateError('configuracaoProvider precisa ser injetado'),
);
