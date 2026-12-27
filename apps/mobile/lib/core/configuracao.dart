import 'package:kairos/core/idioma.dart';
import 'package:riverpod/riverpod.dart';

import 'result.dart';

/// Valores definidos na compilação com `--dart-define`.
final class Configuracao {
  const Configuracao._({
    required this.demo,
    required this.apiUrl,
    required this.tileUrl,
  });

  static const tileUrlPadrao = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final bool demo;

  /// Endereço do servidor. Só pode faltar na demonstração.
  final Uri? apiUrl;

  /// Modelo do endereço das imagens do mapa, com `{z}`, `{x}` e `{y}`.
  final String tileUrl;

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
    );
  }

  static Result<Configuracao> validar({
    required bool demo,
    required String apiUrl,
    required String tileUrl,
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
    return Ok(
      Configuracao._(
        demo: demo,
        apiUrl: apiUrl.isEmpty ? null : Uri.parse(apiUrl),
        tileUrl: tileUrl,
      ),
    );
  }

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
