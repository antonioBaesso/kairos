import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/data/app_de_mapas_aparelho.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

final class _Aparelho extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  _Aparelho(this.abre);

  final bool Function(String url) abre;
  final pedidos = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    expect(options.mode, PreferredLaunchMode.externalApplication);
    pedidos.add(url);
    return abre(url);
  }
}

const _lugar = PontoInteresse(
  id: 'a',
  nome: 'Bar & Café (Centro)',
  categoria: Categoria.bar,
  local: Coordenada(-23.5, -46.6),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = UrlLauncherPlatform.instance;
  tearDown(() {
    UrlLauncherPlatform.instance = original;
    debugDefaultTargetPlatformOverride = null;
  });

  Future<(Result<void>, List<String>)> abrir(
    TargetPlatform plataforma,
    bool Function(String url) abre,
  ) async {
    debugDefaultTargetPlatformOverride = plataforma;
    final aparelho = _Aparelho(abre);
    UrlLauncherPlatform.instance = aparelho;
    final r = await const AppDeMapasAparelho().comoChegar(_lugar);
    return (r, aparelho.pedidos);
  }

  test('Android abre o app de mapas com o ponto e o nome', () async {
    final (r, pedidos) = await abrir(TargetPlatform.android, (_) => true);
    expect(r, isA<Ok<void>>());
    expect(pedidos, hasLength(1));
    expect(pedidos.single, startsWith('geo:-23.5,-46.6?q=-23.5,-46.6('));
    expect(
      Uri.decodeComponent(pedidos.single),
      endsWith('(Bar & Café (Centro))'),
    );
    expect(pedidos.single, isNot(contains('&')));
  });

  test('iOS abre o Mapas da Apple com o destino', () async {
    final (_, pedidos) = await abrir(TargetPlatform.iOS, (_) => true);
    final uri = Uri.parse(pedidos.single);
    expect(uri.host, 'maps.apple.com');
    expect(uri.queryParameters['daddr'], '-23.5,-46.6');
  });

  test('sem app de mapas, abre no navegador', () async {
    for (final recusa in [
      (String url) => url.startsWith('https'),
      (String url) => url.startsWith('https')
          ? true
          : throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    ]) {
      final (r, pedidos) = await abrir(TargetPlatform.android, recusa);
      expect(r, isA<Ok<void>>());
      final uri = Uri.parse(pedidos.last);
      expect(uri.host, 'www.google.com');
      expect(uri.queryParameters['destination'], '-23.5,-46.6');
    }
  });

  test('se nada abre, devolve a falha com mensagem', () async {
    final (r, pedidos) = await abrir(
      TargetPlatform.android,
      (_) => throw PlatformException(code: 'x'),
    );
    expect(pedidos, hasLength(2));
    expect((r as Erro<void>).falha.mensagem, contains('app de mapas'));
  });
}
