import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'imagem_de_site.dart';

/// Completa uma fonte com a foto que o site do próprio lugar publica.
///
/// Os lugares saem na hora, sem esperar. A busca corre por trás, e a foto
/// aparece na consulta seguinte.
final class FotosDosSites implements FontePontos {
  FotosDosSites(
    this._fonte, {
    required http.Client cliente,
    required Relogio relogio,
    required Registrar registrar,
  }) : _cliente = cliente,
       _relogio = relogio,
       _registrar = registrar;

  final FontePontos _fonte;
  final http.Client _cliente;
  final Relogio _relogio;
  final Registrar _registrar;

  /// Só os mais próximos do centro, que são os que o mapa mostra.
  static const _porConsulta = 120;
  static const _aoMesmoTempo = 6;
  static const _maximoGuardado = 5000;
  static const _prazo = Duration(seconds: 8);
  static const _validade = Duration(hours: 24);
  static const _validadeDaFalha = Duration(hours: 1);

  /// Os dados de compartilhamento ficam no começo da página.
  static const _bytesDaPagina = 512 * 1024;

  /// O bastante para achar o tamanho da imagem.
  static const _bytesDaImagem = 256 * 1024;

  /// A foto é aberta no celular, às vezes sem Wi-Fi.
  static const _maiorImagem = 4 * 1024 * 1024;

  final _achadas = <_Pedido, ({String? foto, DateTime ate})>{};
  final _fila = Queue<_Pedido>();
  final _pedidos = <_Pedido>{};
  int _buscando = 0;

  @override
  bool get demonstracao => _fonte.demonstracao;

  @override
  List<String> get atribuicoes => _fonte.atribuicoes;

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    final Result<List<Ponto>> resultado = await _fonte.buscar(area);
    if (resultado case Ok(:final valor)) {
      _procurar(valor, area);
      return Ok([for (final p in valor) _comFoto(p)]);
    }
    return resultado;
  }

  static _Pedido? _pedido(Ponto p) => switch (p.site) {
    // A imagem de um site adulto pode ser explícita
    final site? when p.foto == null && !p.adulto => (site: site, nome: p.nome),
    _ => null,
  };

  Ponto _comFoto(Ponto p) {
    final foto = _achadas[_pedido(p)]?.foto;
    if (foto == null) return p;
    final site = Uri.parse(p.site!);
    return p.comFoto(
      foto,
      CreditoFoto(
        autor: site.host.replaceFirst('www.', ''),
        licenca: 'Site oficial',
        pagina: '$site',
      ),
    );
  }

  void _procurar(List<Ponto> pontos, Area area) {
    final agora = _relogio.agora();
    final faltam = [
      for (final p in pontos)
        if (_pedido(p) case final pedido?)
          (pedido: pedido, metros: area.centro.distanciaAte(p.local)),
    ]..removeWhere((f) => f.metros > area.raioMetros);
    faltam.sort((a, b) => a.metros.compareTo(b.metros));
    for (final (:pedido, metros: _) in faltam.take(_porConsulta)) {
      final achada = _achadas[pedido];
      if ((achada == null || !agora.isBefore(achada.ate)) &&
          _pedidos.add(pedido)) {
        _fila.add(pedido);
      }
    }
    while (_buscando < _aoMesmoTempo && _fila.isNotEmpty) {
      _buscando++;
      unawaited(_esvaziar());
    }
  }

  Future<void> _esvaziar() async {
    var (vistos, fotos) = (0, 0);
    while (_fila.isNotEmpty) {
      final pedido = _fila.removeFirst();
      String? foto;
      var validade = _validade;
      try {
        foto = await _fotoDe(pedido);
      } on Exception {
        validade = _validadeDaFalha;
      }
      _achadas.remove(pedido);
      _achadas[pedido] = (foto: foto, ate: _relogio.agora().add(validade));
      if (_achadas.length > _maximoGuardado) {
        _achadas.remove(_achadas.keys.first);
      }
      _pedidos.remove(pedido);
      vistos++;
      if (foto != null) fotos++;
    }
    _buscando--;
    _registrar('Sites: $fotos fotos em $vistos páginas');
  }

  Future<String?> _fotoDe(_Pedido pedido) async {
    final site = Uri.parse(pedido.site);
    if (deOutraEmpresa(site)) return null;
    final pagina = await _ler(site, 'text/html', _bytesDaPagina);
    if (pagina == null || deOutraEmpresa(pagina.endereco)) return null;
    final imagem = imagemDaPagina(
      _texto(pagina.bytes),
      pagina.endereco,
      pedido.nome,
    );
    if (imagem == null) return null;
    final lida = await _ler(imagem, 'image/', _bytesDaImagem);
    return lida != null &&
            (lida.tamanho ?? 0) <= _maiorImagem &&
            pareceFoto(lida.bytes)
        ? '$imagem'
        : null;
  }

  static String _texto(List<int> bytes) {
    final texto = utf8.decode(bytes, allowMalformed: true);
    // Site antigo, com os acentos em outro código
    return '\u{fffd}'.allMatches(texto).length > 3
        ? latin1.decode(bytes)
        : texto;
  }

  /// O começo do que há em [endereco], até [maximo]. Nulo se não for [tipo].
  Future<_Lido?> _ler(Uri endereco, String tipo, int maximo) async {
    final desistir = Completer<void>();
    Future<_Lido?> ler() async {
      final r = await _cliente.send(
        http.AbortableRequest('GET', endereco, abortTrigger: desistir.future)
          ..headers['user-agent'] = 'KairosApp/1.0'
          ..headers['accept'] = tipo == 'image/' ? 'image/*' : tipo,
      );
      if (r.statusCode != 200 ||
          !(r.headers['content-type'] ?? '').startsWith(tipo)) {
        return null;
      }
      final bytes = <int>[];
      await for (final parte in r.stream) {
        bytes.addAll(parte);
        if (bytes.length >= maximo) break;
      }
      return (
        endereco: r is http.BaseResponseWithUrl
            ? (r as http.BaseResponseWithUrl).url
            : endereco,
        tamanho: r.contentLength,
        bytes: bytes,
      );
    }

    try {
      return await ler().timeout(_prazo);
    } finally {
      desistir.complete();
    }
  }
}

typedef _Pedido = ({String site, String nome});
typedef _Lido = ({Uri endereco, int? tamanho, List<int> bytes});
