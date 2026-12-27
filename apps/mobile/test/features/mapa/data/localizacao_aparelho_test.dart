import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/localizacao_aparelho.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';

final _agora = DateTime.utc(2026, 12, 27, 12);

final class _RelogioParado implements Relogio {
  @override
  DateTime agora() => _agora;
}

Position _posicao(DateTime hora) => Position(
  latitude: -23.5,
  longitude: -46.6,
  timestamp: hora,
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

final class _Plataforma extends GeolocatorPlatform {
  LocationPermission permissao = LocationPermission.whileInUse;
  Object? erro;
  Position? ultima;
  Object? erroNaUltima;
  LocationSettings? ajustes;

  @override
  Future<LocationPermission> checkPermission() async => permissao;

  @override
  Future<LocationPermission> requestPermission() async =>
      erro == null ? permissao : throw erro!;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    ajustes = locationSettings;
    if (erro case final erro?) throw erro;
    return _posicao(_agora);
  }

  StreamController<Position> passos = StreamController();

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    ajustes = locationSettings;
    return passos.stream;
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => erroNaUltima == null ? ultima : throw erroNaUltima!;
}

void main() {
  late _Plataforma plataforma;
  final servico = LocalizacaoAparelho(_RelogioParado());

  setUp(() {
    final anterior = GeolocatorPlatform.instance;
    GeolocatorPlatform.instance = plataforma = _Plataforma();
    addTearDown(() => GeolocatorPlatform.instance = anterior);
  });

  Future<MotivoSemLocalizacao> motivo() async =>
      switch (await servico.posicaoAtual()) {
        Erro(falha: FalhaLocalizacao(:final motivo)) => motivo,
        final outro => fail('esperava falha de localização, veio $outro'),
      };

  test('traduz as permissões do sistema', () async {
    for (final (sistema, esperada) in [
      (LocationPermission.whileInUse, PermissaoLocalizacao.concedida),
      (LocationPermission.always, PermissaoLocalizacao.concedida),
      (LocationPermission.denied, PermissaoLocalizacao.naoConcedida),
      (LocationPermission.deniedForever, PermissaoLocalizacao.negadaParaSempre),
    ]) {
      plataforma.permissao = sistema;
      expect(await servico.permissao(), esperada);
    }
  });

  test('acompanha quem anda', () async {
    final recebidas = <Result<Coordenada>>[];
    final escuta = servico.acompanhar().listen(recebidas.add);
    plataforma.passos.add(_posicao(_agora));
    await pumpEventQueue();
    expect(
      (recebidas.single as Ok<Coordenada>).valor,
      const Coordenada(-23.5, -46.6),
    );
    expect(plataforma.ajustes!.distanceFilter, 20);
    await escuta.cancel();
    expect(plataforma.passos.hasListener, isFalse);
  });

  test('ao seguir, cada problema vira uma falha e encerra', () async {
    for (final (erro, motivo) in const [
      (LocationServiceDisabledException(), MotivoSemLocalizacao.gpsDesligado),
      (PermissionDeniedException('não'), MotivoSemLocalizacao.negada),
      (PositionUpdateException('sinal'), MotivoSemLocalizacao.semSinal),
    ]) {
      plataforma.passos = StreamController();
      final recebidas = servico.acompanhar().toList();
      plataforma.passos.addError(erro);
      final falha = ((await recebidas).single as Erro<Coordenada>).falha;
      expect((falha as FalhaLocalizacao).motivo, motivo);
      expect(plataforma.passos.hasListener, isFalse);
    }
  });

  test('no Android não usa o serviço que abre outro diálogo', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final r = await servico.posicaoAtual();
    expect((r as Ok<Coordenada>).valor, const Coordenada(-23.5, -46.6));
    final ajustes = plataforma.ajustes! as AndroidSettings;
    expect(ajustes.forceLocationManager, isTrue);
    expect(ajustes.timeLimit, isNotNull);
  });

  test('erros do sistema viram motivos', () async {
    plataforma.erro = const LocationServiceDisabledException();
    expect(await motivo(), MotivoSemLocalizacao.gpsDesligado);
    plataforma.erro = const PermissionDeniedException('');
    expect(await motivo(), MotivoSemLocalizacao.negada);
    for (final semSinal in [
      TimeoutException(''),
      const PositionUpdateException('kCLErrorDomain'),
    ]) {
      plataforma.erro = semSinal;
      expect(await motivo(), MotivoSemLocalizacao.semSinal);
    }
  });

  test('pedido repetido ou sem tela usa a permissão que já existe', () async {
    for (final erro in [
      const PermissionRequestInProgressException(''),
      const ActivityMissingException(''),
    ]) {
      plataforma
        ..erro = erro
        ..permissao = LocationPermission.denied;
      expect(await servico.pedirPermissao(), PermissaoLocalizacao.naoConcedida);
    }
  });

  test('permissão retirada durante a procura', () async {
    plataforma
      ..erro = TimeoutException('')
      ..erroNaUltima = const PermissionDeniedException('');
    expect(await motivo(), MotivoSemLocalizacao.negada);
  });

  test('sem sinal, só vale a última posição se for recente', () async {
    plataforma.erro = TimeoutException('');
    plataforma.ultima = _posicao(_agora.subtract(const Duration(minutes: 9)));
    expect(await servico.posicaoAtual(), isA<Ok<Coordenada>>());

    plataforma.ultima = _posicao(_agora.subtract(const Duration(minutes: 11)));
    expect(await motivo(), MotivoSemLocalizacao.semSinal);
  });
}
