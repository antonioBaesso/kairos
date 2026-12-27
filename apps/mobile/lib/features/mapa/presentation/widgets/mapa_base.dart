import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/tema/cores_app.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/widgets/medida.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/coordenada.dart';
import 'onda_do_centro.dart';

/// De onde vêm as imagens do mapa. Os testes trocam para não usar a rede.
final imagensDoMapaProvider = Provider.autoDispose<TileProvider>((ref) {
  final imagens = NetworkTileProvider();
  ref.onDispose(imagens.dispose);
  return imagens;
});

/// Mapa em tela cheia com [centro] no meio.
class MapaBase extends ConsumerStatefulWidget {
  const MapaBase({
    required this.centro,
    required this.rotuloCentro,
    this.margens = EdgeInsets.zero,
    this.camadas = const [],
    this.creditos = const [],
    this.aoMedirCreditos,
    super.key,
  });

  final Coordenada centro;
  final String rotuloCentro;

  /// Partes cobertas por outros elementos; o crédito do mapa fica fora delas.
  final EdgeInsets margens;

  /// Desenhadas sobre o mapa, abaixo do crédito.
  final List<Widget> camadas;

  /// Créditos das fontes de lugares, além do mapa.
  final List<String> creditos;

  /// Recebe a altura do crédito, que cresce com o texto do aparelho.
  final ValueChanged<double>? aoMedirCreditos;

  @override
  ConsumerState<MapaBase> createState() => _MapaBaseState();
}

class _MapaBaseState extends ConsumerState<MapaBase> {
  static const _zoomInicial = 14.5;

  /// Metros a partir dos quais o centro novo é outro lugar, não um passo.
  static const _outroLugar = 2000.0;
  final _controle = MapController();

  LatLng get _centro => LatLng(widget.centro.lat, widget.centro.lng);

  /// Do meio da tela ao meio da parte livre do mapa.
  static Offset _desvio(EdgeInsets margens) => Offset(
    (margens.left - margens.right) / 2,
    (margens.top - margens.bottom) / 2,
  );

  @override
  void didUpdateWidget(MapaBase anterior) {
    super.didUpdateWidget(anterior);
    final mudou =
        anterior.centro != widget.centro || anterior.margens != widget.margens;
    if (!mudou) return;
    final camera = _controle.camera;
    final antes = camera.latLngToScreenOffset(
      LatLng(anterior.centro.lat, anterior.centro.lng),
    );
    final meio =
        camera.nonRotatedSize.center(Offset.zero) + _desvio(anterior.margens);
    // Se a pessoa arrastou o mapa, ele fica onde ela deixou
    final noMeio = (antes - meio).distance < 1;
    final outroLugar =
        anterior.centro.distanciaAte(widget.centro) > _outroLugar;
    if (outroLugar || noMeio) {
      _controle.move(
        _centro,
        outroLugar ? _zoomInicial : camera.zoom,
        offset: _desvio(widget.margens),
      );
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _controle,
            options: MapOptions(
              initialCenter: _centro,
              initialZoom: _zoomInicial,
              minZoom: 11,
              maxZoom: 18,
              onMapReady: () => _controle.move(
                _centro,
                _zoomInicial,
                offset: _desvio(widget.margens),
              ),
              backgroundColor: cores.mapaPapel,
              interactionOptions: const InteractionOptions(
                // Sem girar: o norte fica sempre para cima, como nas bolhas
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              ColorFiltered(
                colorFilter: _pintar(cores.mapaTinta, cores.mapaPapel),
                child: TileLayer(
                  urlTemplate: ref.watch(configuracaoProvider).tileUrl,
                  tileProvider: ref.watch(imagensDoMapaProvider),
                  userAgentPackageName: 'br.com.baesso.kairos',
                ),
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _centro,
                    width: 160,
                    height: 120,
                    child: _MarcadorCentro(widget.rotuloCentro),
                  ),
                ],
              ),
              ...widget.camadas,
            ],
          ),
        ),
        Positioned(
          left: widget.margens.left + Espacos.xs,
          bottom: widget.margens.bottom + Espacos.xs,
          right: Espacos.xs,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Medida(
              aoMudar: (altura) => widget.aoMedirCreditos?.call(altura),
              child: _Creditos(widget.creditos),
            ),
          ),
        ),
      ],
    );
  }
}

/// Redesenha o mapa entre duas cores: o que era preto vira [tinta] e o que era
/// branco vira [papel].
ColorFilter _pintar(Color tinta, Color papel) {
  List<double> canal(double de, double ate) => [
    0.2126 * (ate - de),
    0.7152 * (ate - de),
    0.0722 * (ate - de),
    0,
    de * 255,
  ];
  return ColorFilter.matrix([
    ...canal(tinta.r, papel.r),
    ...canal(tinta.g, papel.g),
    ...canal(tinta.b, papel.b),
    ...[0, 0, 0, 1, 0],
  ]);
}

class _MarcadorCentro extends StatelessWidget {
  const _MarcadorCentro(this.rotulo);

  final String rotulo;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        OndaDoCentro(cor: cores.acao.withValues(alpha: 0.19)),
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: cores.acao,
            border: Border.all(color: cores.superficie, width: 3),
          ),
          child: const SizedBox.square(dimension: 24),
        ),
        Positioned(
          top: 82,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: cores.texto,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Espacos.xs,
                vertical: Espacos.xxs,
              ),
              child: Text(
                rotulo,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: cores.superficie),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Creditos extends StatelessWidget {
  const _Creditos(this.fontes);

  final List<String> fontes;

  @override
  Widget build(BuildContext context) {
    final cores = CoresApp.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: cores.superficie.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Cantos.etiqueta),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Espacos.xs,
          vertical: Espacos.xxs,
        ),
        child: Text(
          // O mapa e os lugares podem ter o mesmo crédito
          {
            tr(
              '© OpenStreetMap contributors',
              '© colaboradores do OpenStreetMap',
            ),
            ...fontes,
          }.join(' · '),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: cores.textoSecundario),
        ),
      ),
    );
  }
}
