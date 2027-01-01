import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/api_de_comentarios.dart';
import 'apoio/comentarios_na_memoria.dart';
import 'apoio/contrato_exclusao.dart';
import 'apoio/google_falso.dart';

void main() {
  contratoDaExclusao(() {
    final banco = ComentariosNaMemoria();
    return (armazem: banco, hashes: banco, vinculos: banco);
  });

  group('pela API', () {
    late ApiDeComentarios servidor;
    late GoogleFalso google;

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

    Future<(int, dynamic, Response)> excluir(String? quem) =>
        servidor.pedir('DELETE', '/v1/conta', quem: quem);

    test('o token que ainda não venceu deixa de valer na hora', () async {
      final ana = google.token('ana');
      expect((await servidor.publicar(ana)).$1, 201);
      expect((await excluir(ana)).$1, 204);
      final (status, json, _) = await servidor.publicar(ana);
      expect((status, (json as Map)['codigo']), (401, 'conta_excluida'));
      expect((await servidor.pedir('GET', bar, quem: ana)).$1, 401);
      expect((await servidor.pedir('GET', bar)).$2['total'], 0);
      expect((await excluir(ana)).$1, 204);
      // Uma conta nova com o mesmo e-mail tem outro id no Firebase
      expect((await servidor.publicar(google.token('ana-2'))).$1, 201);
    });

    test('pede a senha digitada há pouco', () async {
      final ana = google.token('ana');
      servidor.relogio.hora = servidor.relogio.hora.add(
        const Duration(minutes: 6),
      );
      final (status, json, _) = await excluir(ana);
      expect(status, 403);
      expect((json as Map)['codigo'], 'senha_necessaria');
      expect((await servidor.publicar(ana)).$1, 201);
      expect((await excluir(google.token('ana'))).$1, 204);
    });

    test('quem comentou demais ainda pode excluir', () async {
      for (var i = 0; i < 30; i++) {
        // Devagar, para não chegar ao limite do IP
        servidor.relogio.hora = servidor.relogio.hora.add(
          const Duration(seconds: 10),
        );
        await servidor.publicar(
          google.token('ana'),
          onde: '/v1/lugares/osm/n${i + 1}/comentarios',
        );
      }
      final ana = google.token('ana');
      expect((await servidor.publicar(ana)).$1, 429);
      expect((await excluir(ana)).$1, 204);
    });

    test('não exige e-mail confirmado, mas exige conta', () async {
      expect((await excluir(google.token('a', confirmado: false))).$1, 204);
      expect((await excluir(null)).$1, 401);
      expect((await excluir(await servidor.pessoa())).$1, 403);
    });

    test('com o banco fora do ar, nada muda', () async {
      final ana = google.token('ana');
      await servidor.publicar(ana);
      servidor.banco.foraDoAr = true;
      expect((await excluir(ana)).$1, 503);
      servidor.banco.foraDoAr = false;
      expect((await servidor.pedir('GET', bar, quem: ana)).$2['total'], 1);
      expect(servidor.log.join(), isNot(contains(ana)));
      expect(servidor.log.last, startsWith('GET '));
      expect(servidor.log.join(), contains('DELETE /v1/conta 503'));
    });
  });
}
