import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:kairos/core/widgets/movimento.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/coordenada.dart';
import '../../domain/layout_bolhas.dart';
import '../../domain/ponto_interesse.dart';
import 'bolha_com_rotulo.dart';
import 'cena.dart';
import 'crescimento.dart';
import 'flutuacao.dart';

/// Bolhas sobre o mapa, dentro do `FlutterMap`.
///
/// Enquanto a pessoa arrasta ou aproxima, elas ficam presas ao mapa. A
/// arrumação só é refeita a cada trecho andado e quando ele para: refeita a
/// cada quadro, as bolhas pulavam e piscavam.
class CamadaBolhas extends StatefulWidget {
  const CamadaBolhas({
    required this.lugares,
    required this.centro,
    required this.agora,
    required this.aoTocar,
    required this.aoTocarGrupo,
    this.doGosto = const {},
    this.favoritos = const {},
    this.margens = EdgeInsets.zero,
    this.botao,
    super.key,
  });

  final List<PontoInteresse> lugares;

  /// Ids dos que combinam com a pessoa e ganham a borda de destaque.
  final Set<String> doGosto;

  /// Ids dos que ganham um coração.
  final Set<String> favoritos;

  /// De onde as distâncias são medidas.
  final Coordenada centro;
  final DateTime agora;

  final ValueChanged<PontoInteresse> aoTocar;
  final ValueChanged<List<PontoInteresse>> aoTocarGrupo;

  /// Partes da tela cobertas por outros elementos.
  final EdgeInsets margens;

  /// Onde está o botão flutuante, que as bolhas não podem cobrir.
  final Rect? botao;

  @override
  State<CamadaBolhas> createState() => _CamadaBolhasState();
}

class _CamadaBolhasState extends State<CamadaBolhas>
    with SingleTickerProviderStateMixin {
  static const _alturaRotulo = 38.0;
  static const _maiorTexto = 2.0;

  /// Quanto o mapa anda até a arrumação ser refeita, em dp e em zoom.
  static const _trecho = 72.0;
  static const _trechoDeZoom = 0.3;

  /// Segundos sem o mapa se mexer para dizer que ele parou.
  static const _pausa = 0.1;

  final _cena = Cena();
  late final _relogio = createTicker(_passar);
  Duration _ultimo = Duration.zero;

  /// Há quanto tempo o mapa está parado. Nulo se nada mudou desde a arrumação.
  double? _parado;
  late MapCamera _camera;
  MapCamera? _daArrumacao;
  double _escala = 1;
  bool _movimento = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _camera = MapCamera.of(context);
    final escala = MediaQuery.textScalerOf(context)
        .scale(1)
        .clamp(1.0, _maiorTexto);
    final movimento = !semMovimento(context);
    final mudouATela = escala != _escala || movimento != _movimento;
    _escala = escala;
    _movimento = movimento;
    if (mudouATela || !movimento || _andouUmTrecho) {
      _arrumar();
    } else {
      _parado = 0;
      _ligar();
    }
  }

  @override
  void didUpdateWidget(CamadaBolhas anterior) {
    super.didUpdateWidget(anterior);
    _arrumar();
  }

  @override
  void dispose() {
    _relogio.dispose();
    super.dispose();
  }

  bool get _andouUmTrecho {
    final antes = _daArrumacao;
    if (antes == null || antes.nonRotatedSize != _camera.nonRotatedSize) {
      return true;
    }
    final meio = _camera.nonRotatedSize.center(Offset.zero);
    return (_camera.zoom - antes.zoom).abs() >= _trechoDeZoom ||
        (_camera.latLngToScreenOffset(antes.center) - meio).distance >= _trecho;
  }

  void _arrumar() {
    _parado = null;
    _daArrumacao = _camera;
    _cena.arrumar(_vagas(), _camera, movimento: _movimento);
    if (_movimento) {
      _ligar();
    } else {
      _relogio.stop();
    }
  }

  void _ligar() {
    if (_relogio.isActive) return;
    _ultimo = Duration.zero;
    _relogio.start();
  }

  void _passar(Duration desdeOInicio) {
    final segundos = (desdeOInicio - _ultimo).inMicroseconds / 1e6;
    _ultimo = desdeOInicio;
    if (segundos <= 0) return;
    setState(() {
      if (_parado case final parado?) {
        _parado = parado + segundos;
        if (_parado! >= _pausa) _arrumar();
      }
      if (!_cena.avancar(segundos) && _parado == null) _relogio.stop();
    });
  }

  double _altura(double diametro) => diametro + _alturaRotulo * _escala;

  List<Vaga> _vagas() {
    final camera = _camera;
    final centro = widget.centro;
    final area = widget.margens.deflateRect(
      Offset.zero & camera.nonRotatedSize,
    );
    if (area.width <= 0 || area.height <= 0) return const [];
    QuadroMapa quadro(Offset origem) => QuadroMapa(
      largura: area.width,
      altura: area.height,
      origem: Point(origem.dx - area.left, origem.dy - area.top),
      metrosPorPixel: _metrosPorPixel(camera.zoom, centro.lat),
      // Duas vizinhas podem flutuar uma na direção da outra
      alturaRotulo: _alturaRotulo * _escala + 2 * Flutuacao.alcance,
      obstaculo: switch (widget.botao) {
        null => null,
        final b => (
          centro: Point(b.center.dx - area.left, b.center.dy - area.top),
          raio: b.longestSide / 2 + Flutuacao.alcance,
        ),
      },
    );

    // Se a pessoa arrastou o mapa para longe, as bolhas partem do meio da tela
    var quadroAtual = quadro(
      camera.latLngToScreenOffset(LatLng(centro.lat, centro.lng)),
    );
    Coordenada? partida;
    if (!quadroAtual.comportaOrigem) {
      final meio = camera.screenOffsetToLatLng(area.center);
      partida = Coordenada(meio.latitude, meio.longitude);
      quadroAtual = quadro(area.center);
    }
    final layout = calcularLayout(
      widget.lugares,
      centro: centro,
      agora: widget.agora,
      partida: partida,
      quadro: quadroAtual,
    );
    Offset naTela(Point<double> p) => area.topLeft + Offset(p.x, p.y);
    return [
      for (final (i, b) in layout.bolhas.indexed)
        Vaga(
          id: b.lugar.id,
          centro: naTela(b.posicao),
          diametro: b.diametro,
          ordem: i,
          aspecto: [
            b.lugar,
            b.distancia,
            b.diametro,
            widget.doGosto.contains(b.lugar.id),
            widget.favoritos.contains(b.lugar.id),
            widget.agora,
            _escala,
          ],
          construir: (ordem) => Crescimento(
            diametro: b.diametro,
            altura: _altura(b.diametro),
            ordem: ordem,
            child: BolhaComRotulo(
              lugar: b.lugar,
              doGosto: widget.doGosto.contains(b.lugar.id),
              favorito: widget.favoritos.contains(b.lugar.id),
              metros: b.distancia,
              diametro: b.diametro,
              largura: _altura(b.diametro),
              agora: widget.agora,
              aoTocar: () => widget.aoTocar(b.lugar),
            ),
          ),
        ),
      if (layout.grupo case final g?)
        Vaga(
          id: 'grupo',
          centro: naTela(g.posicao),
          diametro: Bolha.menorDiametro,
          // Por cima: é o único caminho para os que não couberam
          ordem: -1,
          desliza: false,
          aspecto: [...g.lugares, _escala],
          construir: (_) =>
              BolhaDoGrupo(g, aoTocar: () => widget.aoTocarGrupo(g.lugares)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => RitmoFlutuacao(
    builder: (ritmo) =>
        Stack(children: [for (final b in _cena.todas) _posicionar(b, ritmo)]),
  );

  Widget _posicionar(NaCena b, Animation<double> ritmo) {
    final Vaga(:id, :diametro) = b.vaga;
    final centro = b.centroEm(_camera);
    final lado = _altura(diametro);
    return Positioned(
      key: b.chave,
      left: centro.dx - lado / 2,
      top: centro.dy - diametro / 2,
      width: lado,
      height: lado,
      child: IgnorePointer(
        ignoring: b.saindo,
        child: ExcludeSemantics(
          excluding: b.saindo,
          child: Opacity(
            opacity: b.presenca,
            alwaysIncludeSemantics: true,
            child: Transform.scale(
              scale: 0.7 + 0.3 * b.presenca,
              alignment: Alignment(0, diametro / lado - 1),
              // Acima disso o rótulo cobriria a bolha vizinha
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: _maiorTexto,
                child: id == 'grupo'
                    ? b.filho
                    : Flutuacao(ritmo: ritmo, semente: id, child: b.filho),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static double _metrosPorPixel(double zoom, double lat) =>
      156543.03392 * cos(lat * pi / 180) / pow(2, zoom);
}
