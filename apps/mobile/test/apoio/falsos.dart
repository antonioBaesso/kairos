import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';

const ondeEstou = Coordenada(-23.5614, -46.6559);

final class LocalizacaoFalsa implements ServicoLocalizacao {
  LocalizacaoFalsa({
    this.ligado = true,
    this.atual = PermissaoLocalizacao.concedida,
    this.resposta = PermissaoLocalizacao.concedida,
    this.posicao = const Ok(ondeEstou),
  });

  bool ligado;
  PermissaoLocalizacao atual;

  /// O que a pessoa responde ao pedido do sistema.
  PermissaoLocalizacao resposta;
  Result<Coordenada> posicao;

  /// Quando existe, a posição só chega depois de completado.
  Completer<void>? espera;
  final chamadas = <String>[];

  @override
  Future<bool> gpsLigado() async => ligado;

  @override
  Future<PermissaoLocalizacao> permissao() async => atual;

  @override
  Future<PermissaoLocalizacao> pedirPermissao() async {
    chamadas.add('pedido');
    return atual = resposta;
  }

  @override
  Future<Result<Coordenada>> posicaoAtual() async {
    chamadas.add('posição');
    await espera?.future;
    return posicao;
  }

  @override
  Future<void> abrirAjustesDoApp() async => chamadas.add('ajustes do app');

  @override
  Future<void> abrirAjustesDeLocalizacao() async =>
      chamadas.add('ajustes de localização');
}

/// Imagens do mapa sem rede.
final class ImagensFalsas extends TileProvider {
  final enderecos = <String>{};

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    enderecos.add(getTileUrl(coordinates, options));
    return MemoryImage(_pixel);
  }
}

final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);
