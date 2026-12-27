import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/rotas_externas.dart';

const ondeEstou = Coordenada(-23.5614, -46.6559);

/// Domingo, 27/12/2026, 20h30 em São Paulo.
final noiteDeDomingo = DateTime.utc(2026, 12, 27, 23, 30);

final class RelogioParado implements Relogio {
  RelogioParado(this.hora);

  DateTime hora;

  @override
  DateTime agora() => hora;
}

final class LugaresFalsos implements RepositorioLugares {
  LugaresFalsos([List<PontoInteresse> lugares = const []])
    : resposta = Ok(
        LugaresProximos(lugares: lugares, atualizadoEm: noiteDeDomingo),
      );

  Result<LugaresProximos> resposta;

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final pedidos = <Coordenada>[];

  @override
  Future<Result<LugaresProximos>> buscar(Coordenada centro) async {
    pedidos.add(centro);
    final agora = resposta;
    await espera?.future;
    return agora;
  }
}

final class AppDeMapasFalso implements AppDeMapas {
  Result<void> resposta = const Ok(null);

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final pedidos = <String>[];

  @override
  Future<Result<void>> comoChegar(PontoInteresse lugar) async {
    pedidos.add(lugar.id);
    await espera?.future;
    return resposta;
  }
}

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

  /// Posições enquanto a pessoa anda.
  final passos = StreamController<Coordenada>.broadcast();

  @override
  Stream<Coordenada> acompanhar() => passos.stream;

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
    return imagemFalsa;
  }
}

final imagemFalsa = MemoryImage(_pixel);

final Uint8List _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);
