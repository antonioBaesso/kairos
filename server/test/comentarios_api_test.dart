import 'package:http/testing.dart';
import 'package:server/core/segredo.dart';
import 'package:server/http/comentarios.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/api_de_comentarios.dart';

void main() {
  late ApiDeComentarios servidor;
  setUp(() => servidor = ApiDeComentarios());

  test('publica, lê, edita e apaga', () async {
    final ana = await servidor.pessoa();
    final (status, criado, _) = await servidor.publicar(ana);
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
    final (_, lido, _) = await servidor.pedir('GET', bar);
    expect(lido, {
      'total': 1,
      'comentarios': [
        {...criado, 'meu': false},
      ],
      'proximo': null,
      'meu': null,
      'meus': <Object>[],
    });
    final (_, meu, _) = await servidor.pedir('GET', bar, quem: ana);
    expect((meu as Map)['meu'], criado);

    servidor.relogio.hora = servidor.relogio.hora.add(
      const Duration(minutes: 1),
    );
    final (editou, editado, _) = await servidor.pedir(
      'PUT',
      '/v1/comentarios/$id',
      quem: ana,
      corpo: {'apelido': 'Ana', 'texto': 'Mudei'},
    );
    expect(editou, 200);
    expect((editado as Map)['editadoEm'], '2027-01-01T12:01:00.000Z');
    expect(
      (await servidor.pedir('DELETE', '/v1/comentarios/$id', quem: ana)).$1,
      204,
    );
    final (_, vazio, _) = await servidor.pedir('GET', bar);
    expect((vazio as Map)['total'], 0);
  });

  test('sem identidade não publica; com a de outra pessoa não edita', () async {
    final ana = await servidor.pessoa();
    final bia = await servidor.pessoa();
    expect((await servidor.publicar(null)).$1, 401);
    expect((await servidor.publicar('${'a' * 64}.${'b' * 64}')).$1, 401);
    // O id certo com o segredo de outra pessoa
    final trocada = '${ana.split('.')[0]}.${bia.split('.')[1]}';
    expect((await servidor.publicar(trocada)).$1, 401);

    final (_, criado, _) = await servidor.publicar(ana);
    final caminho = '/v1/comentarios/${(criado as Map)['id']}';
    final corpo = {'apelido': 'Bia', 'texto': 'Oi'};
    expect(
      (await servidor.pedir('PUT', caminho, quem: bia, corpo: corpo)).$1,
      403,
    );
    expect((await servidor.pedir('DELETE', caminho, quem: bia)).$1, 403);
    expect(
      (await servidor.pedir('DELETE', '/v1/comentarios/nada', quem: bia)).$1,
      404,
    );
  });

  test('o servidor guarda só o hash do segredo', () async {
    final ana = await servidor.pessoa();
    final [id, segredo] = ana.split('.');
    expect(servidor.banco.hashes.keys, [id]);
    expect(servidor.banco.hashes[id], isNot(contains(segredo)));
  });

  test('envio repetido devolve o mesmo; sem a chave, recusa', () async {
    final ana = await servidor.pessoa();
    final (_, um, _) = await servidor.publicar(ana, chave: 'a' * 16);
    final (status, dois, _) = await servidor.publicar(ana, chave: 'a' * 16);
    expect(status, 200);
    expect(dois, um);
    expect((await servidor.publicar(ana)).$1, 409);
    expect((await servidor.publicar(ana, chave: 'curta')).$1, 400);
  });

  test('recusa pedido inválido com a razão', () async {
    final ana = await servidor.pessoa();
    for (final (r, trecho) in [
      (await servidor.publicar(ana, texto: '<b>'), 'HTML'),
      (await servidor.publicar(ana, texto: 'a.com'), 'endereços'),
      (await servidor.publicar(ana, texto: ''), '500'),
      (
        await servidor.publicar(ana, onde: '/v1/lugares/demo/x/comentarios'),
        'lugar',
      ),
      (await servidor.pedir('GET', '$bar?limite=51'), 'limite'),
      (await servidor.pedir('GET', '$bar?limite=a'), 'limite'),
    ]) {
      expect(r.$1, 400);
      expect((r.$2 as Map)['erro'], contains(trecho));
    }
  });

  test('três denúncias ocultam, e a moderação restaura', () async {
    final ana = await servidor.pessoa();
    final (_, criado, _) = await servidor.publicar(ana);
    final id = (criado as Map)['id'];
    final denuncias = '/v1/comentarios/$id/denuncias';
    final (errado, motivos, _) = await servidor.pedir(
      'POST',
      denuncias,
      quem: await servidor.pessoa(),
      corpo: {'motivo': 'feio'},
    );
    expect(errado, 400);
    expect((motivos as Map)['erro'], contains('spam'));
    for (var i = 0; i < 3; i++) {
      final r = await servidor.pedir(
        'POST',
        denuncias,
        quem: await servidor.pessoa(),
        corpo: {'motivo': 'spam'},
      );
      expect(r.$1, 204);
    }
    final (_, lido, _) = await servidor.pedir('GET', bar, quem: ana);
    expect((lido as Map)['total'], 0);
    expect((lido['meu'] as Map)['oculto'], isTrue);

    const fila = '/v1/moderacao/comentarios';
    expect((await servidor.pedir('GET', fila)).$1, 401);
    expect((await servidor.pedir('GET', fila, quem: ana)).$1, 401);
    final (_, ocultos, _) = await servidor.pedir(
      'GET',
      fila,
      quem: segredoDeTeste,
    );
    final oculto = ((ocultos as Map)['comentarios'] as List).single as Map;
    expect(oculto['lugar'], 'osm/n123');
    expect(oculto['denuncias'], {'spam': 3});
    final r = await servidor.pedir(
      'POST',
      '$fila/$id',
      quem: segredoDeTeste,
      corpo: {'acao': 'restaurar'},
    );
    expect(r.$1, 204);
    expect(((await servidor.pedir('GET', bar)).$2 as Map)['total'], 1);

    servidor.api = servidor.criar();
    expect((await servidor.pedir('GET', fila, quem: segredoDeTeste)).$1, 404);
    expect((await servidor.pedir('GET', fila, quem: '')).$1, 404);
  });

  test('limites por autor, por IP e de novas identidades', () async {
    final ana = await servidor.pessoa();
    Future<(int, dynamic, Response)> tentar(String quem, String ip) =>
        servidor.pedir('DELETE', '/v1/comentarios/nada', quem: quem, ip: ip);
    for (var i = 0; i < 30; i++) {
      expect((await tentar(ana, '10.1.0.$i')).$1, 404);
    }
    final (status, _, r) = await tentar(ana, '10.1.1.1');
    expect(status, 429);
    expect(r.headers['retry-after'], '3600');
    // Ler continua livre
    expect((await servidor.pedir('GET', bar, quem: ana)).$1, 200);

    for (var i = 0; i < 20; i++) {
      expect((await tentar('x', '10.2.0.1')).$1, 401);
    }
    expect((await tentar('x', '10.2.0.1')).$1, 429);
    expect((await tentar('x', '10.2.0.2')).$1, 401);

    for (var i = 1; i < 20; i++) {
      await servidor.pessoa();
    }
    expect((await servidor.pedir('POST', '/v1/aparelhos')).$1, 429);
    servidor.relogio.hora = servidor.relogio.hora.add(const Duration(days: 1));
    await servidor.pessoa();
  });

  test(
    'trocar de endereço na mesma rede IPv6 não escapa dos limites',
    () async {
      Future<int> criarEm(String ip) async =>
          (await servidor.pedir('POST', '/v1/aparelhos', ip: ip)).$1;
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
    final ana = await servidor.pessoa();
    for (final desligar in [
      () => servidor.banco.foraDoAr = true,
      () => servidor.api = servidor.criar(ligado: false),
    ]) {
      desligar();
      for (final r in [
        await servidor.pedir('GET', bar),
        await servidor.pedir('POST', '/v1/aparelhos'),
        await servidor.publicar(ana),
        await servidor.pedir('DELETE', '/v1/comentarios/x', quem: ana),
      ]) {
        expect(r.$1, 503);
        expect((r.$2 as Map)['erro'], isNotEmpty);
      }
      servidor.banco.foraDoAr = false;
    }
  });

  test('o log não traz texto, apelido, lugar, IP nem credencial', () async {
    final ana = await servidor.pessoa();
    final (_, criado, _) = await servidor.publicar(ana, texto: 'segredinho');
    final id = (criado as Map)['id'] as String;
    await servidor.pedir('GET', '$bar?depois=$id', quem: ana);
    await servidor.pedir('DELETE', '/v1/comentarios/$id', quem: ana);
    final tudo = servidor.log.join('\n');
    expect(tudo, contains('POST /v1/lugares/<fonte>/<id>/comentarios 201'));
    expect(tudo, contains('DELETE /v1/comentarios/<id> 204'));
    for (final t in ['segredinho', 'Ana', 'n123', '10.0.0.1', id, ana]) {
      expect(tudo, isNot(contains(t)));
    }
  });

  test('a demonstração e a falta de banco desligam os comentários', () {
    ServicoDeComentarios? ligar(Map<String, String> ambiente) =>
        criarComentarios(
          ambiente,
          servidor.relogio,
          servidor.log.add,
          MockClient((_) async => throw StateError('sem rede')),
        );
    const url = 'postgres://u:senha-secreta@localhost/k?sslmode=disable';
    expect(ligar({}), isNull);
    expect(ligar({'DATABASE_URL': url, 'DEMO': 'true'}), isNull);
    expect(servidor.log, isEmpty);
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
    expect(servidor.log, hasLength(4));
    expect(servidor.log.join(), isNot(contains('senha-secreta')));
    expect(
      ligar({'DATABASE_URL': url, 'SEGREDO_DA_MODERACAO': segredoDeTeste})
          ?.segredoDaModeracao,
      segredoDeTeste,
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
