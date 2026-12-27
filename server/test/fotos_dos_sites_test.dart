import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/cliente_publico.dart';
import 'package:server/data/fotos_dos_sites.dart';
import 'package:server/data/imagem_de_site.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

const _centro = Coordenada(-23.5614, -46.6559);
const _area = Area(centro: _centro, raioMetros: 3000);

final class _Relogio implements Relogio {
  const _Relogio(this.async);

  final FakeAsync async;

  @override
  DateTime agora() => DateTime.utc(2026, 12, 27, 15).add(async.elapsed);
}

final class _Fonte implements FontePontos {
  _Fonte(this.pontos);

  List<Ponto> pontos;

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => const ['Mapa'];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async => Ok(pontos);
}

Ponto _bar({
  String id = 'a',
  String nome = "Café d'Ávila",
  String? site = 'https://www.cafedavila.com.br/',
  String? foto,
  double norte = 0,
}) => Ponto(
  id: id,
  nome: nome,
  categoria: Categoria.bar,
  local: Coordenada(_centro.lat + norte, _centro.lng),
  site: site,
  foto: foto,
);

/// Começo de um JPEG com este tamanho.
List<int> _jpeg(int largura, int altura) => [
  ...[0xff, 0xd8, 0xff, 0xe0, 0, 4, 0, 0, 0xff, 0xc0, 0, 17, 8],
  ...[altura >> 8, altura & 0xff, largura >> 8, largura & 0xff],
  ...List.filled(20, 0),
];

String _pagina({
  String titulo = 'Caf&#233; d&#x27;&#193;vila | S&atilde;o Paulo',
  String imagem = '/fotos/salao.jpg?a=1&amp;b=2',
}) =>
    '<html><head><title>$titulo</title>'
    "<meta content='$imagem' property='og:image'></head></html>";

http.Response _html(String corpo) => http.Response(
  corpo,
  200,
  headers: {'content-type': 'text/html; charset=utf-8'},
);

http.Response _imagem(List<int> bytes) =>
    http.Response.bytes(bytes, 200, headers: {'content-type': 'image/jpeg'});

void main() {
  /// Consulta, deixa a busca terminar e consulta de novo.
  (List<Ponto>, List<Ponto>, List<Uri>) consultar(
    List<Ponto> pontos,
    FutureOr<http.Response> Function(http.Request) responder, {
    List<String>? log,
  }) => fakeAsync((async) {
    final pedidos = <Uri>[];
    final fonte = FotosDosSites(
      _Fonte(pontos),
      cliente: MockClient((r) async {
        pedidos.add(r.url);
        return responder(r);
      }),
      relogio: _Relogio(async),
      registrar: (log ?? []).add,
    );
    List<Ponto> agora() {
      late Result<List<Ponto>> r;
      unawaited(fonte.buscar(_area).then((v) => r = v));
      async.flushMicrotasks();
      return (r as Ok<List<Ponto>>).valor;
    }

    final antes = agora();
    async.elapse(const Duration(minutes: 1));
    return (antes, agora(), pedidos);
  });

  test('os lugares saem sem foto, e ela chega na consulta seguinte', () {
    final log = <String>[];
    final (antes, depois, pedidos) = consultar(
      [_bar()],
      (r) => r.url.path == '/' ? _html(_pagina()) : _imagem(_jpeg(1200, 800)),
      log: log,
    );
    expect(antes.single.foto, isNull);
    const foto = 'https://www.cafedavila.com.br/fotos/salao.jpg?a=1&b=2';
    expect(depois.single.foto, foto);
    expect(
      depois.single.creditoFoto,
      const CreditoFoto(
        autor: 'cafedavila.com.br',
        licenca: 'Site oficial',
        pagina: 'https://www.cafedavila.com.br/',
      ),
    );
    // A segunda consulta aproveita a primeira busca
    expect(pedidos, hasLength(2));
    expect(log, contains('Sites: 1 fotos em 1 páginas'));
  });

  test('quem já tem foto, não tem site ou usa rede social fica como está', () {
    final (_, depois, pedidos) = consultar([
      _bar(foto: 'https://exemplo.org/a.jpg'),
      _bar(id: 'b', site: null),
      _bar(id: 'c', site: 'https://www.instagram.com/cafedavila'),
      _bar(id: 'd', norte: 0.5),
    ], (_) => _html(_pagina()));
    expect(pedidos, isEmpty);
    expect(depois.first.foto, 'https://exemplo.org/a.jpg');
    expect(depois.skip(1).map((p) => p.foto), everyElement(isNull));
  });

  test('sem foto se a imagem não for uma foto do tamanho certo', () {
    for (final imagem in [
      _imagem(_jpeg(800, 800)),
      _imagem(_jpeg(300, 200)),
      _imagem(_jpeg(1800, 500)),
      _imagem([0x89, 0x50, 0x4e, 0x47, ...List.filled(40, 0)]),
      _html('não é imagem'),
      http.Response('', 404),
      http.Response.bytes(
        [..._jpeg(1200, 800), ...List.filled(5 * 1024 * 1024, 0)],
        200,
        headers: {'content-type': 'image/jpeg'},
      ),
    ]) {
      final (_, depois, pedidos) = consultar([
        _bar(),
      ], (r) => r.url.path == '/' ? _html(_pagina()) : imagem);
      expect(pedidos, hasLength(2));
      expect(depois.single.foto, isNull);
    }
  });

  test('a falha não derruba os lugares nem insiste antes de uma hora', () {
    fakeAsync((async) {
      var pedidos = 0;
      final fonte = FotosDosSites(
        _Fonte([_bar()]),
        cliente: MockClient((_) async {
          pedidos++;
          throw http.ClientException('caiu');
        }),
        relogio: _Relogio(async),
        registrar: (_) {},
      );
      void consultar() {
        unawaited(fonte.buscar(_area));
        async.elapse(const Duration(minutes: 1));
      }

      consultar();
      consultar();
      expect(pedidos, 1);
      async.elapse(const Duration(hours: 1));
      consultar();
      expect(pedidos, 2);
    });
  });

  test('site que não responde é abandonado, e poucos são lidos por vez', () {
    fakeAsync((async) {
      var (abertos, maximo) = (0, 0);
      final log = <String>[];
      final fonte = FotosDosSites(
        _Fonte([
          for (var i = 0; i < 20; i++) _bar(id: '$i', nome: 'Bar número $i'),
        ]),
        cliente: MockClient((_) {
          abertos++;
          if (abertos > maximo) maximo = abertos;
          Timer(const Duration(seconds: 7), () => abertos--);
          return Completer<http.Response>().future;
        }),
        relogio: _Relogio(async),
        registrar: log.add,
      );
      unawaited(fonte.buscar(_area));
      async.elapse(const Duration(minutes: 1));
      expect(maximo, 6);
      expect(log, hasLength(6));
    });
  });

  group('imagem da página', () {
    final site = Uri.parse('https://exemplo.com.br/');
    String? imagem(String html, {String nome = "Café d'Ávila"}) =>
        imagemDaPagina(html, site, nome)?.toString();

    test('exige que a página fale do lugar', () {
      expect(imagem(_pagina()), isNotNull);
      expect(imagem(_pagina(titulo: 'Domínio à venda')), isNull);
      expect(imagem(_pagina(titulo: 'O Bar'), nome: 'Bar'), isNull);
    });

    test('recusa marca, rede social e endereço estranho', () {
      for (final ruim in [
        '/img/Logo-novo.jpg',
        'https://scontent.cdninstagram.com/a.jpg',
        'data:image/png;base64,AAAA',
        'https://localhost/a.jpg',
        '',
      ]) {
        expect(imagem(_pagina(imagem: ruim)), isNull, reason: ruim);
      }
    });

    test('troca http por https', () {
      expect(
        imagem(_pagina(imagem: 'http://cdn.exemplo.com/a b.jpg')),
        'https://cdn.exemplo.com/a%20b.jpg',
      );
    });
  });

  test('tamanho de JPEG e dos três tipos de WebP', () {
    List<int> webp(String tipo, Map<int, int> bytes) {
      final b = Uint8List(40)
        ..setAll(0, 'RIFF'.codeUnits)
        ..setAll(8, 'WEBP$tipo'.codeUnits);
      bytes.forEach((onde, valor) => b[onde] = valor);
      return b;
    }

    expect(tamanhoDaImagem(_jpeg(1200, 630)), (1200, 630));
    expect(tamanhoDaImagem(webp('VP8X', {24: 0xaf, 25: 4, 27: 0x1f, 28: 3})), (
      1200,
      800,
    ));
    expect(tamanhoDaImagem(webp('VP8 ', {26: 0xb0, 27: 4, 28: 0x20, 29: 3})), (
      1200,
      800,
    ));
    // 1199 e 799 em 14 bits cada
    const bits = 1199 | 799 << 14;
    expect(
      tamanhoDaImagem(
        webp('VP8L', {
          21: bits & 0xff,
          22: bits >> 8 & 0xff,
          23: bits >> 16 & 0xff,
          24: bits >> 24 & 0xff,
        }),
      ),
      (1200, 800),
    );
    expect(tamanhoDaImagem(const [0xff, 0xd8, 0, 0, 0, 0]), isNull);
  });

  group('cliente público', () {
    test('recusa a rede do servidor', () {
      for (final ip in [
        '127.0.0.1',
        '10.1.2.3',
        '172.20.0.1',
        '192.168.0.1',
        '169.254.169.254',
        '100.64.0.1',
        '0.0.0.0',
        '224.0.0.1',
        '::1',
        'fe80::1',
        'fd00::1',
        '::ffff:127.0.0.1',
        '2002:7f00:1::',
      ]) {
        expect(enderecoPublico(InternetAddress(ip)), isFalse, reason: ip);
      }
      for (final ip in ['8.8.8.8', '172.32.0.1', '2606:4700::1111']) {
        expect(enderecoPublico(InternetAddress(ip)), isTrue, reason: ip);
      }
    });

    test('não conecta a um servidor desta máquina', () async {
      final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var visitas = 0;
      servidor.listen((r) {
        visitas++;
        unawaited(r.response.close());
      });
      addTearDown(() => servidor.close(force: true));
      final cliente = criarClientePublico();
      addTearDown(cliente.close);
      for (final alvo in ['127.0.0.1:${servidor.port}', '127.0.0.1']) {
        await expectLater(
          cliente.get(Uri.parse('http://$alvo/')),
          throwsA(isA<Exception>()),
        );
      }
      expect(visitas, 0);
    });
  });
}
