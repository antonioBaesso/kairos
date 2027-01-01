import 'dart:convert';

import 'package:server/application/acompanhar_pontos.dart';
import 'package:server/application/buscar_pontos.dart';
import 'package:server/application/comentar.dart';
import 'package:server/application/perguntar.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/fonte_demonstracao.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/autor.dart';
import 'package:server/http/api.dart';
import 'package:server/http/comentarios.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/comentarios_na_memoria.dart';

class _Relogio implements Relogio {
  DateTime hora = DateTime.utc(2027, 1, 1, 12);
  @override
  DateTime agora() => hora;
}

/// Como seria um login: a credencial é o token de uma conta.
class _Login implements Autores {
  @override
  Future<Result<Autor?>> reconhecer(String credencial) async =>
      Ok(credencial.startsWith('conta-') ? Autor(credencial) : null);
}

const _segredo = 'segredo-da-moderacao-com-32-letras';
const _bar = '/v1/lugares/osm/n123/comentarios';

void main() {
  late ComentariosNaMemoria banco;
  late _Relogio relogio;
  late List<String> log;
  late Handler api;
  var chaves = 0;

  Handler criar({Autores? autores, bool ligado = true, String? moderacao}) {
    final buscar = BuscarPontos(
      fonte: FonteDemonstracao(relogio),
      relogio: relogio,
    );
    final aparelhos = IdentidadeDeAparelho(
      hashes: banco,
      sortear: sortearSegredo,
      agora: relogio.agora,
    );
    return criarApi(
      buscarPontos: buscar,
      acompanharPontos: AcompanharPontos(buscar),
      perguntar: Perguntar(buscarPontos: buscar, assistente: null),
      relogio: relogio,
      registrar: log.add,
      pedidosPorMinuto: 1000,
      cabecalhoIp: 'x-ip',
      comentarios: !ligado
          ? null
          : (
              comentar: Comentar(
                armazem: banco,
                relogio: relogio,
                novoId: sortearSegredo,
              ),
              autores: autores ?? aparelhos,
              aparelhos: aparelhos,
              segredoDaModeracao: moderacao,
            ),
    );
  }

  setUp(() {
    banco = ComentariosNaMemoria();
    relogio = _Relogio();
    log = [];
    api = criar(moderacao: _segredo);
  });

  Future<(int, dynamic, Response)> pedir(
    String metodo,
    String caminho, {
    String? quem,
    Object? corpo,
    String? chave,
    String ip = '10.0.0.1',
  }) async {
    final r = await api(
      Request(
        metodo,
        Uri.parse('http://localhost$caminho'),
        headers: {
          'x-ip': ip,
          if (quem != null) 'authorization': 'Bearer $quem',
          'idempotency-key': ?chave,
        },
        body: corpo == null ? null : jsonEncode(corpo),
      ),
    );
    final texto = await r.readAsString();
    return (r.statusCode, texto.isEmpty ? null : jsonDecode(texto), r);
  }

  Future<String> pessoa() async {
    final (status, json, _) = await pedir('POST', '/v1/aparelhos');
    expect(status, 201);
    return (json as Map)['credencial'] as String;
  }

  Future<(int, dynamic, Response)> publicar(
    String? quem, {
    String texto = 'Bom lugar',
    String? chave,
    String onde = _bar,
  }) => pedir(
    'POST',
    onde,
    quem: quem,
    chave: chave ?? 'chave-de-envio-${chaves++}',
    corpo: {'apelido': 'Ana', 'texto': texto},
  );

  test('publica, lê, edita e apaga', () async {
    final ana = await pessoa();
    final (status, criado, _) = await publicar(ana);
    expect(status, 201);
    final id = (criado as Map)['id'] as String;
    expect(criado, {
      'id': id,
      'apelido': 'Ana',
      'texto': 'Bom lugar',
      'criadoEm': '2027-01-01T12:00:00.000Z',
      'editadoEm': null,
      'meu': true,
      'oculto': false,
    });

    // Ler não exige identidade, e ninguém vê de quem é
    final (_, lido, _) = await pedir('GET', _bar);
    expect(lido, {
      'total': 1,
      'comentarios': [
        {...criado, 'meu': false},
      ],
      'proximo': null,
      'meu': null,
    });
    final (_, meu, _) = await pedir('GET', _bar, quem: ana);
    expect((meu as Map)['meu'], criado);

    relogio.hora = relogio.hora.add(const Duration(minutes: 1));
    final (editou, editado, _) = await pedir(
      'PUT',
      '/v1/comentarios/$id',
      quem: ana,
      corpo: {'apelido': 'Ana', 'texto': 'Mudei'},
    );
    expect(editou, 200);
    expect((editado as Map)['editadoEm'], '2027-01-01T12:01:00.000Z');
    expect((await pedir('DELETE', '/v1/comentarios/$id', quem: ana)).$1, 204);
    final (_, vazio, _) = await pedir('GET', _bar);
    expect((vazio as Map)['total'], 0);
  });

  test('sem identidade não publica; com a de outra pessoa não edita', () async {
    final ana = await pessoa();
    final bia = await pessoa();
    expect((await publicar(null)).$1, 401);
    expect((await publicar('${'a' * 64}.${'b' * 64}')).$1, 401);
    // O id certo com o segredo de outra pessoa
    final trocada = '${ana.split('.')[0]}.${bia.split('.')[1]}';
    expect((await publicar(trocada)).$1, 401);

    final (_, criado, _) = await publicar(ana);
    final caminho = '/v1/comentarios/${(criado as Map)['id']}';
    final corpo = {'apelido': 'Bia', 'texto': 'Oi'};
    expect((await pedir('PUT', caminho, quem: bia, corpo: corpo)).$1, 403);
    expect((await pedir('DELETE', caminho, quem: bia)).$1, 403);
    expect((await pedir('DELETE', '/v1/comentarios/nada', quem: bia)).$1, 404);
  });

  test('o servidor guarda só o hash do segredo', () async {
    final ana = await pessoa();
    final [id, segredo] = ana.split('.');
    expect(banco.hashes.keys, [id]);
    expect(banco.hashes[id], isNot(contains(segredo)));
  });

  test('envio repetido devolve o mesmo; sem a chave, recusa', () async {
    final ana = await pessoa();
    final (_, um, _) = await publicar(ana, chave: 'a' * 16);
    final (status, dois, _) = await publicar(ana, chave: 'a' * 16);
    expect(status, 200);
    expect(dois, um);
    expect((await publicar(ana)).$1, 409);
    expect((await publicar(ana, chave: 'curta')).$1, 400);
  });

  test('recusa pedido inválido com a razão', () async {
    final ana = await pessoa();
    for (final (r, trecho) in [
      (await publicar(ana, texto: '<b>'), 'HTML'),
      (await publicar(ana, texto: 'a.com'), 'endereços'),
      (await publicar(ana, texto: ''), '500'),
      (await publicar(ana, onde: '/v1/lugares/demo/x/comentarios'), 'lugar'),
      (await pedir('GET', '$_bar?limite=51'), 'limite'),
      (await pedir('GET', '$_bar?limite=a'), 'limite'),
    ]) {
      expect(r.$1, 400);
      expect((r.$2 as Map)['erro'], contains(trecho));
    }
  });

  test('três denúncias ocultam, e a moderação restaura', () async {
    final ana = await pessoa();
    final (_, criado, _) = await publicar(ana);
    final id = (criado as Map)['id'];
    final denuncias = '/v1/comentarios/$id/denuncias';
    final (errado, motivos, _) = await pedir(
      'POST',
      denuncias,
      quem: await pessoa(),
      corpo: {'motivo': 'feio'},
    );
    expect(errado, 400);
    expect((motivos as Map)['erro'], contains('spam'));
    for (var i = 0; i < 3; i++) {
      final r = await pedir(
        'POST',
        denuncias,
        quem: await pessoa(),
        corpo: {'motivo': 'spam'},
      );
      expect(r.$1, 204);
    }
    final (_, lido, _) = await pedir('GET', _bar, quem: ana);
    expect((lido as Map)['total'], 0);
    expect((lido['meu'] as Map)['oculto'], isTrue);

    const fila = '/v1/moderacao/comentarios';
    expect((await pedir('GET', fila)).$1, 401);
    expect((await pedir('GET', fila, quem: ana)).$1, 401);
    final (_, ocultos, _) = await pedir('GET', fila, quem: _segredo);
    final oculto = ((ocultos as Map)['comentarios'] as List).single as Map;
    expect(oculto['lugar'], 'osm/n123');
    expect(oculto['denuncias'], {'spam': 3});
    final r = await pedir(
      'POST',
      '$fila/$id',
      quem: _segredo,
      corpo: {'acao': 'restaurar'},
    );
    expect(r.$1, 204);
    expect(((await pedir('GET', _bar)).$2 as Map)['total'], 1);

    api = criar();
    expect((await pedir('GET', fila, quem: _segredo)).$1, 404);
    expect((await pedir('GET', fila, quem: '')).$1, 404);
  });

  test('limites por autor, por IP e de novas identidades', () async {
    final ana = await pessoa();
    Future<(int, dynamic, Response)> tentar(String quem, String ip) =>
        pedir('DELETE', '/v1/comentarios/nada', quem: quem, ip: ip);
    for (var i = 0; i < 30; i++) {
      expect((await tentar(ana, '10.1.0.$i')).$1, 404);
    }
    final (status, _, r) = await tentar(ana, '10.1.1.1');
    expect(status, 429);
    expect(r.headers['retry-after'], '3600');
    // Ler continua livre
    expect((await pedir('GET', _bar, quem: ana)).$1, 200);

    for (var i = 0; i < 20; i++) {
      expect((await tentar('x', '10.2.0.1')).$1, 401);
    }
    expect((await tentar('x', '10.2.0.1')).$1, 429);
    expect((await tentar('x', '10.2.0.2')).$1, 401);

    for (var i = 1; i < 20; i++) {
      await pessoa();
    }
    expect((await pedir('POST', '/v1/aparelhos')).$1, 429);
    relogio.hora = relogio.hora.add(const Duration(days: 1));
    await pessoa();
  });

  test(
    'trocar de endereço na mesma rede IPv6 não escapa dos limites',
    () async {
      Future<int> criarEm(String ip) async =>
          (await pedir('POST', '/v1/aparelhos', ip: ip)).$1;
      for (var i = 1; i <= 20; i++) {
        expect(await criarEm('2001:db8:1:1::$i'), 201);
      }
      expect(await criarEm('2001:db8:1:1:ffff::1'), 429);
      expect(await criarEm('2001:db8:1:2::1'), 201);
      // IPv4 escrito como IPv6 é o mesmo de antes
      for (var i = 1; i <= 20; i++) {
        expect(await criarEm(i.isOdd ? '10.9.0.1' : '::ffff:10.9.0.1'), 201);
      }
      expect(await criarEm('10.9.0.1'), 429);
      expect(await criarEm('::ffff:10.9.0.2'), 201);
    },
  );

  test('sem banco ou com ele fora do ar, 503 em tudo', () async {
    final ana = await pessoa();
    for (final desligar in [
      () => banco.foraDoAr = true,
      () => api = criar(ligado: false),
    ]) {
      desligar();
      for (final r in [
        await pedir('GET', _bar),
        await pedir('POST', '/v1/aparelhos'),
        await publicar(ana),
        await pedir('DELETE', '/v1/comentarios/x', quem: ana),
      ]) {
        expect(r.$1, 503);
        expect((r.$2 as Map)['erro'], isNotEmpty);
      }
      banco.foraDoAr = false;
    }
  });

  test('com outra identidade, as regras são as mesmas', () async {
    api = criar(autores: _Login());
    final (status, criado, _) = await publicar('conta-ana');
    expect(status, 201);
    final caminho = '/v1/comentarios/${(criado as Map)['id']}';
    expect((await pedir('DELETE', caminho, quem: 'conta-bia')).$1, 403);
    expect((await pedir('DELETE', caminho, quem: 'conta-ana')).$1, 204);
    expect((await publicar('token-qualquer')).$1, 401);
  });

  test('o log não traz texto, apelido, lugar, IP nem credencial', () async {
    final ana = await pessoa();
    final (_, criado, _) = await publicar(ana, texto: 'segredinho');
    final id = (criado as Map)['id'] as String;
    await pedir('GET', '$_bar?depois=$id', quem: ana);
    await pedir('DELETE', '/v1/comentarios/$id', quem: ana);
    final tudo = log.join('\n');
    expect(tudo, contains('POST /v1/lugares/<fonte>/<id>/comentarios 201'));
    expect(tudo, contains('DELETE /v1/comentarios/<id> 204'));
    for (final t in ['segredinho', 'Ana', 'n123', '10.0.0.1', id, ana]) {
      expect(tudo, isNot(contains(t)));
    }
  });

  test('a demonstração e a falta de banco desligam os comentários', () {
    ServicoDeComentarios? ligar(Map<String, String> ambiente) =>
        criarComentarios(ambiente, relogio, log.add);
    const url = 'postgres://u:senha-secreta@localhost/k?sslmode=disable';
    expect(ligar({}), isNull);
    expect(ligar({'DATABASE_URL': url, 'DEMO': 'true'}), isNull);
    expect(log, isEmpty);
    for (final errada in ['mysql://u:senha-secreta@h/k', '$url&x=1', '::']) {
      expect(ligar({'DATABASE_URL': errada}), isNull);
    }
    expect(ligar({'DATABASE_URL': url})?.segredoDaModeracao, isNull);
    expect(
      ligar({
        'DATABASE_URL': '$url&channel_binding=require',
        'SEGREDO_DA_MODERACAO': 'curto',
      })?.segredoDaModeracao,
      isNull,
    );
    expect(log, hasLength(4));
    expect(log.join(), isNot(contains('senha-secreta')));
    expect(
      ligar({'DATABASE_URL': url, 'SEGREDO_DA_MODERACAO': _segredo})
          ?.segredoDaModeracao,
      _segredo,
    );
  });

  test('o segredo sorteado tem 32 bytes e não se repete', () {
    final a = sortearSegredo();
    expect(a, matches(r'^[0-9a-f]{64}$'));
    expect(sortearSegredo(), isNot(a));
    expect(iguaisEmTempoFixo('abc', 'abc'), isTrue);
    expect(iguaisEmTempoFixo('abc', 'abd'), isFalse);
    expect(iguaisEmTempoFixo('abc', 'abcd'), isFalse);
  });
}
