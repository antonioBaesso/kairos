import 'package:kairos/core/result.dart';

import 'coordenada.dart';

enum PermissaoLocalizacao {
  concedida,

  /// Ainda dá para pedir.
  naoConcedida,

  /// O sistema não mostra mais o pedido; só muda nos ajustes do aparelho.
  negadaParaSempre,
}

/// Motivo de não haver localização.
final class FalhaLocalizacao extends Falha {
  const FalhaLocalizacao(this.motivo, super.mensagem);

  final MotivoSemLocalizacao motivo;
}

enum MotivoSemLocalizacao { negada, negadaParaSempre, gpsDesligado, semSinal }

/// Localização do aparelho, só com o app em uso.
abstract interface class ServicoLocalizacao {
  Future<bool> gpsLigado();
  Future<PermissaoLocalizacao> permissao();

  /// Mostra o pedido do sistema.
  Future<PermissaoLocalizacao> pedirPermissao();
  Future<Result<Coordenada>> posicaoAtual();

  /// Cada posição nova enquanto a pessoa anda. Uma falha encerra.
  Stream<Result<Coordenada>> acompanhar();
  Future<void> abrirAjustesDoApp();
  Future<void> abrirAjustesDeLocalizacao();
}
