import 'package:fake_async/fake_async.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/juntar_fontes.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/data/fonte_com_cache.dart';
import 'package:server/domain/coordenada.dart';
import 'package:server/domain/fonte_pontos.dart';
import 'package:server/domain/ponto.dart';
import 'package:test/test.dart';

final class RelogioDoTeste implements Relogio {
  const RelogioDoTeste([this.async]);

  final FakeAsync? async;

  @override
  DateTime agora() =>
      DateTime.utc(2026, 12, 27, 15).add(async?.elapsed ?? Duration.zero);
}

final class FonteFalsa implements FontePontos {
  FonteFalsa(this.resposta, [this.nome = 'Fonte']);

  Result<List<Ponto>> resposta;
  final String nome;
  Duration demora = Duration.zero;
  final areas = <Area>[];

  @override
  bool get demonstracao => false;

  @override
  List<String> get atribuicoes => [nome];

  @override
  Future<Result<List<Ponto>>> buscar(Area area) async {
    areas.add(area);
    if (demora > Duration.zero) await Future<void>.delayed(demora);
    return resposta;
  }
}

const falhou = Erro<List<Ponto>>(FonteIndisponivel('fora do ar'));
const centro = Coordenada(-23.5614, -46.6559);
const area = Area(centro: centro, raioMetros: 3000);

Ponto ponto(
  String id, {
  String? nome,
  double norte = 0,
  Categoria categoria = Categoria.bar,
  List<Programacao> programacao = const [],
}) => Ponto(
  id: id,
  nome: nome ?? id,
  categoria: categoria,
  local: Coordenada(centro.lat + norte, centro.lng),
  programacao: programacao,
);

final show = Programacao(
  titulo: 'Show',
  descricao: '',
  inicio: DateTime.utc(2026, 12, 28),
);

void main() {
  group('juntar fontes', () {
    Future<Result<List<Ponto>>> juntar(
      Result<List<Ponto>> a,
      Result<List<Ponto>> b,
    ) => JuntarFontes([FonteFalsa(a), FonteFalsa(b)]).buscar(area);

    test('a falha de uma não derruba a outra', () async {
      final bar = ponto('bar');
      for (final r in [
        await juntar(Ok([bar]), falhou),
        await juntar(falhou, Ok([bar])),
      ]) {
        expect((r as Ok<List<Ponto>>).valor, [bar]);
      }
    });

    test(
      'falha se todas falharem, ou se a que sobrou não achou nada',
      () async {
        expect(await juntar(falhou, falhou), isA<Erro<List<Ponto>>>());
        expect(await juntar(falhou, const Ok([])), isA<Erro<List<Ponto>>>());
        expect(
          await juntar(const Ok([]), const Ok([])),
          isA<Ok<List<Ponto>>>(),
        );
      },
    );

    test('o evento entra no lugar que já existe, se for o mesmo', () async {
      final r = await juntar(
        Ok([ponto('osm', nome: 'Teatro São José')]),
        Ok([
          ponto(
            'a',
            nome: 'TEATRO SAO JOSE',
            norte: 0.0005,
            programacao: [show],
          ),
          ponto('b', nome: 'Teatro São José', norte: 0.01, programacao: [show]),
        ]),
      );
      final pontos = (r as Ok<List<Ponto>>).valor;
      expect(pontos.map((p) => p.id), ['osm', 'b']);
      expect(pontos.map((p) => p.programacao), [
        [show],
        [show],
      ]);
    });

    test('homônimos vizinhos da mesma fonte continuam separados', () async {
      final a = ponto('a', nome: 'Bar');
      final b = ponto('b', nome: 'Bar', norte: 0.0005);
      final um = await JuntarFontes([
        FonteFalsa(Ok([a, b])),
      ]).buscar(area);
      expect((um as Ok<List<Ponto>>).valor, [a, b]);
      final dois = await juntar(Ok([ponto('c')]), Ok([a, b]));
      expect((dois as Ok<List<Ponto>>).valor.skip(1), [a, b]);
    });

    test('mostra o crédito de todas', () {
      final juntas = JuntarFontes([
        FonteFalsa(falhou, 'A'),
        FonteFalsa(falhou, 'B'),
      ]);
      expect(juntas.atribuicoes, ['A', 'B']);
    });
  });

  group('guardar', () {
    late FonteFalsa fonte;
    setUp(() => fonte = FonteFalsa(Ok([ponto('bar')])));

    Result<List<Ponto>>? pedir(
      FakeAsync async,
      FontePontos cache, [
      Area onde = area,
    ]) {
      Result<List<Ponto>>? r;
      cache.buscar(onde).then((v) => r = v);
      async.flushMicrotasks();
      return r;
    }

    test('quem está perto aproveita a mesma resposta por uma hora', () {
      fakeAsync((async) {
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        expect(pedir(async, cache), isA<Ok<List<Ponto>>>());
        async.elapse(const Duration(minutes: 59));
        const perto = Coordenada(-23.5601, -46.6601);
        pedir(async, cache, const Area(centro: perto, raioMetros: 3000));
        expect(fonte.areas, hasLength(1));
        async.elapse(const Duration(minutes: 1));
        pedir(async, cache);
        expect(fonte.areas, hasLength(2));
      });
    });

    test('a posição exata não sai do servidor, e a área toda é coberta', () {
      fakeAsync((async) {
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        // Um canto do quadrado, o pior caso
        const canto = Coordenada(0.00499, 0.00499);
        pedir(async, cache, const Area(centro: canto, raioMetros: 3000));
        final pedida = fonte.areas.single;
        expect(pedida.centro, const Coordenada(0, 0));
        expect(
          pedida.raioMetros,
          greaterThan(3000 + pedida.centro.distanciaAte(canto)),
        );
      });
    });

    test('raios parecidos usam a mesma resposta', () {
      fakeAsync((async) {
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        for (final raio in const [2001, 2500, 3000]) {
          pedir(async, cache, Area(centro: centro, raioMetros: raio));
        }
        expect(fonte.areas.single.raioMetros, greaterThan(3000));
      });
    });

    test('pedidos ao mesmo tempo viram um só', () {
      fakeAsync((async) {
        fonte.demora = const Duration(seconds: 2);
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        final respostas = <Result<List<Ponto>>>[];
        cache.buscar(area).then(respostas.add);
        cache.buscar(area).then(respostas.add);
        async.elapse(const Duration(seconds: 2));
        expect(respostas, everyElement(isA<Ok<List<Ponto>>>()));
        expect(respostas, hasLength(2));
        expect(fonte.areas, hasLength(1));
      });
    });

    test('fonte lenta: avisa em 8 s, e a próxima tentativa aproveita', () {
      fakeAsync((async) {
        fonte.demora = const Duration(seconds: 12);
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        Result<List<Ponto>>? r;
        cache.buscar(area).then((v) => r = v);
        async.elapse(const Duration(seconds: 8));
        expect(r, isA<Erro<List<Ponto>>>());
        async.elapse(const Duration(seconds: 4));
        expect(pedir(async, cache), isA<Ok<List<Ponto>>>());
        expect(fonte.areas, hasLength(1));
      });
    });

    test('fora do ar: usa a lista anterior por um dia e não insiste', () {
      fakeAsync((async) {
        final cache = FonteComCache(fonte, RelogioDoTeste(async));
        pedir(async, cache);
        fonte.resposta = falhou;
        async.elapse(const Duration(hours: 2));
        expect(pedir(async, cache), isA<Ok<List<Ponto>>>());
        expect(pedir(async, cache), isA<Ok<List<Ponto>>>());
        expect(fonte.areas, hasLength(2));
        async.elapse(const Duration(seconds: 30));
        pedir(async, cache);
        expect(fonte.areas, hasLength(3));
        async.elapse(const Duration(hours: 22));
        expect(pedir(async, cache), isA<Erro<List<Ponto>>>());
      });
    });

    test('guarda um número limitado de regiões', () {
      fakeAsync((async) {
        final cache = FonteComCache(fonte, RelogioDoTeste(async), maximo: 2);
        Area em(double lat) =>
            Area(centro: Coordenada(lat, 0), raioMetros: 3000);
        for (final lat in [1.0, 2.0, 1.0, 3.0, 1.0]) {
          pedir(async, cache, em(lat));
        }
        expect(fonte.areas.map((a) => a.centro.lat), [1, 2, 3]);
        pedir(async, cache, em(2));
        expect(fonte.areas, hasLength(4));
      });
    });
  });

  test('muitos restaurantes não escondem o cinema', () async {
    final buscar = BuscarPontos(
      fonte: FonteFalsa(
        Ok([
          for (var i = 60; i > 0; i--)
            ponto('r$i', norte: i / 10000, categoria: Categoria.restaurante),
          ponto('cine', norte: 0.02, categoria: Categoria.cinema),
        ]),
      ),
      relogio: const RelogioDoTeste(),
    );
    final r = await buscar(area, Categoria.values.toSet());
    final ids = (r as Ok<PontosEncontrados>).valor.pontos.map(
      (p) => p.ponto.id,
    );
    expect(ids, [for (var i = 1; i <= 40; i++) 'r$i', 'cine']);
  });
}
