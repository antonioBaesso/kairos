import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';

import '../domain/coordenada.dart';
import '../domain/localizacao.dart';

FalhaLocalizacao get _desligado => FalhaLocalizacao(
  MotivoSemLocalizacao.gpsDesligado,
  tr(
    'Location is turned off on this device.',
    'A localização do aparelho está desligada.',
  ),
);

FalhaLocalizacao get _semSinal => FalhaLocalizacao(
  MotivoSemLocalizacao.semSinal,
  tr(
    "We couldn't find your location right now.",
    'Não conseguimos encontrar sua localização agora.',
  ),
);

FalhaLocalizacao get _negada => FalhaLocalizacao(
  MotivoSemLocalizacao.negada,
  tr(
    "Without permission, we can't show what is near you.",
    'Sem a permissão, não dá para mostrar o que está perto de você.',
  ),
);

final class LocalizacaoAparelho implements ServicoLocalizacao {
  const LocalizacaoAparelho(this._relogio);

  final Relogio _relogio;

  static const _espera = Duration(seconds: 12);

  /// Metros entre uma posição e a próxima.
  static const _passo = 20;

  /// Até quando a última posição conhecida ainda vale como a atual.
  static const _validade = Duration(minutes: 10);

  /// Direto no sistema: o serviço do Google mostraria outro diálogo depois da
  /// permissão, e recusá-lo pareceria GPS desligado.
  static bool get _semGoogle => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> gpsLigado() => Geolocator.isLocationServiceEnabled();

  @override
  Future<PermissaoLocalizacao> permissao() async =>
      _traduzir(await Geolocator.checkPermission());

  @override
  Future<PermissaoLocalizacao> pedirPermissao() async {
    try {
      return _traduzir(await Geolocator.requestPermission());
    } on PermissionRequestInProgressException {
      return permissao();
    } on ActivityMissingException {
      return permissao();
    }
  }

  @override
  Future<Result<Coordenada>> posicaoAtual() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: _semGoogle
            ? AndroidSettings(forceLocationManager: true, timeLimit: _espera)
            : const LocationSettings(timeLimit: _espera),
      );
      return Ok(Coordenada(p.latitude, p.longitude));
    } on LocationServiceDisabledException {
      return Erro(_desligado);
    } on PermissionDeniedException {
      return Erro(_negada);
    } on TimeoutException {
      return _ultimaPosicao();
    } on PositionUpdateException {
      return _ultimaPosicao();
    }
  }

  @override
  Stream<Result<Coordenada>> acompanhar() =>
      Geolocator.getPositionStream(
        locationSettings: _semGoogle
            ? AndroidSettings(
                forceLocationManager: true,
                distanceFilter: _passo,
              )
            : const LocationSettings(distanceFilter: _passo),
      ).transform(
        StreamTransformer.fromHandlers(
          handleData: (p, saida) =>
              saida.add(Ok(Coordenada(p.latitude, p.longitude))),
          handleError: (erro, pilha, saida) {
            if (erro is! Exception) return saida.addError(erro, pilha);
            saida
              ..add(
                Erro(switch (erro) {
                  LocationServiceDisabledException() => _desligado,
                  PermissionDeniedException() => _negada,
                  _ => _semSinal,
                }),
              )
              ..close();
          },
        ),
      );

  /// Sem sinal agora: serve a última posição, se for recente.
  Future<Result<Coordenada>> _ultimaPosicao() async {
    final Position? ultima;
    try {
      ultima = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: _semGoogle,
      );
    } on PermissionDeniedException {
      return Erro(_negada);
    }
    if (ultima != null &&
        _relogio.agora().difference(ultima.timestamp) <= _validade) {
      return Ok(Coordenada(ultima.latitude, ultima.longitude));
    }
    return Erro(_semSinal);
  }

  @override
  Future<void> abrirAjustesDoApp() => Geolocator.openAppSettings();

  @override
  Future<void> abrirAjustesDeLocalizacao() => Geolocator.openLocationSettings();

  static PermissaoLocalizacao _traduzir(LocationPermission p) => switch (p) {
    LocationPermission.always ||
    LocationPermission.whileInUse => PermissaoLocalizacao.concedida,
    LocationPermission.deniedForever => PermissaoLocalizacao.negadaParaSempre,
    LocationPermission.denied ||
    LocationPermission.unableToDetermine => PermissaoLocalizacao.naoConcedida,
  };
}
