import 'package:server/core/segredo.dart';
import 'package:server/domain/autor.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/api_de_comentarios.dart';
import 'apoio/comentarios_na_memoria.dart';
import 'apoio/contrato_vinculos.dart';
import 'apoio/google_falso.dart';

void main() {
  contratoDosVinculos(() {
    final banco = ComentariosNaMemoria();
    return (armazem: banco, hashes: banco, vinculos: banco);
  });

  group('pela API', () {
    late ApiDeComentarios servidor;
    late GoogleFalso google;
    const caminho = '/v1/conta/aparelhos';

    setUp(() {
      servidor = ApiDeComentarios();
      google = GoogleFalso(servidor.relogio.agora);
      servidor.api = servidor.criar(
        contas: criarContas(
          {'FIREBASE_PROJECT_ID': projeto, 'SEGREDO_DE_CONTA': segredoDeConta},
          servidor.relogio,
          servidor.log.add,
          google.cliente,
        ),
      );
    });

    test('leva os comentários, e o aparelho sozinho deixa de valer', () async {
      final aparelho = await servidor.pessoa();
      final (_, criado, _) = await servidor.publicar(aparelho);
      final (_, tem, _) = await servidor.pedir(
        'GET',
        '/v1/aparelhos/eu',
        quem: aparelho,
      );
      expect(tem, {'comentarios': 1});
      for (var i = 0; i < 2; i++) {
        final (status, json, _) = await servidor.pedir(
          'POST',
          caminho,
          quem: google.token('ana'),
          corpo: {'credencial': aparelho},
        );
        expect(status, 200);
        expect(json, {'comentarios': 1});
      }
      expect((await servidor.publicar(aparelho)).$1, 401);
      expect(
        (await servidor.pedir('GET', '/v1/aparelhos/eu', quem: aparelho)).$1,
        401,
      );

      // Em outro aparelho, com a mesma conta
      final (_, lido, _) = await servidor.pedir(
        'GET',
        bar,
        quem: google.token('ana'),
      );
      expect(((lido as Map)['meus'] as List).single, criado);
      expect(lido['meu'], criado);
      expect(((lido['comentarios'] as List).single as Map)['meu'], isTrue);

      // Sem conta, o próximo nasce de outra identidade
      expect((await servidor.publicar(await servidor.pessoa())).$1, 201);
    });

    test('recusa o que não serve', () async {
      final aparelho = await servidor.pessoa();
      Future<int> levar(String? quem, Object? corpo) async =>
          (await servidor.pedir('POST', caminho, quem: quem, corpo: corpo)).$1;
      final corpo = {'credencial': aparelho};
      expect(await levar(null, corpo), 401);
      expect(await levar(aparelho, corpo), 403);
      expect(await levar(google.token('ana', confirmado: false), corpo), 403);
      for (final ruim in [
        <String, Object?>{},
        {'credencial': 1},
      ]) {
        expect(await levar(google.token('ana'), ruim), 400);
      }
      expect(await levar(google.token('ana'), {'credencial': 'x'}), 404);
      expect(await levar(google.token('ana'), corpo), 200);
      expect(await levar(google.token('bia'), corpo), 409);
    });

    test('com o banco fora do ar nada muda', () async {
      final aparelho = await servidor.pessoa();
      servidor.banco.foraDoAr = true;
      final (status, _, _) = await servidor.pedir(
        'POST',
        caminho,
        quem: google.token('ana'),
        corpo: {'credencial': aparelho},
      );
      expect(status, 503);
      servidor.banco.foraDoAr = false;
      expect((await servidor.publicar(aparelho)).$1, 201);
      expect(servidor.log.join(), isNot(contains(aparelho)));
    });
  });

  test('uma conta tem todos os seus ids', () {
    final a = sortearSegredo();
    final ana = Autor.conta('conta-x', aparelhos: {a});
    expect(ana.ids, {'conta-x', a});
    expect(ana.escreveu(a), isTrue);
    expect(ana.escreveu('outro'), isFalse);
  });
}
