import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  static Result<Configuracao> doAmbiente() => validar(
    demo: const bool.fromEnvironment('DEMO', defaultValue: true),
    apiUrl: const String.fromEnvironment('API_URL'),
    tileUrl: const String.fromEnvironment(
      'TILE_URL',
      defaultValue: tileUrlPadrao,
    ),
  );

  static Result<Configuracao> validar({
    required bool demo,
    required String apiUrl,
    required String tileUrl,
  }) {
    if (apiUrl.isEmpty && !demo) {
      return const Erro(
        FalhaConfiguracao('Informe API_URL para usar o app com DEMO=false.'),
      );
    }
    if (apiUrl.isNotEmpty && !_enderecoWeb(apiUrl)) {
      return const Erro(
        FalhaConfiguracao(
          'API_URL precisa ser um endereço http ou https completo.',
        ),
      );
    }
    final temCoordenadas = ['{z}', '{x}', '{y}'].every(tileUrl.contains);
    if (!temCoordenadas || !_enderecoWeb(tileUrl)) {
      return const Erro(
        FalhaConfiguracao(
          'TILE_URL precisa ser um endereço http ou https com {z}, {x} e {y}.',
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

  static bool _enderecoWeb(String texto) {
    final uri = Uri.tryParse(texto);
    return uri != null &&
        !texto.contains(RegExp(r'\s')) &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.isNotEmpty;
  }
}

/// Preenchido na abertura do app, com a configuração já validada.
final configuracaoProvider = Provider<Configuracao>(
  (ref) => throw StateError('configuracaoProvider precisa ser injetado'),
);
