import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../bin/comentarios.dart';
import 'apoio/api_de_comentarios.dart';
import 'apoio/google_falso.dart';

void main() {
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

  test('a pessoa cuida do que é dela em qualquer aparelho', () async {
    final (status, criado, _) = await servidor.publicar(google.token('ana'));
    expect(status, 201);
    final caminho = '/v1/comentarios/${(criado as Map)['id']}';
    // Outro token da mesma pessoa, como em outro aparelho
    servidor.relogio.hora = servidor.relogio.hora.add(
      const Duration(minutes: 5),
    );
    final outro = google.token('ana');
    final (_, lido, _) = await servidor.pedir('GET', bar, quem: outro);
    expect(((lido as Map)['meu'] as Map)['id'], criado['id']);
    final corpo = {'apelido': 'Ana', 'texto': 'Mudei'};
    expect(
      (await servidor.pedir('PUT', caminho, quem: outro, corpo: corpo)).$1,
      200,
    );
    final bia = google.token('bia');
    expect(
      (await servidor.pedir('PUT', caminho, quem: bia, corpo: corpo)).$1,
      403,
    );
    expect((await servidor.pedir('DELETE', caminho, quem: bia)).$1, 403);
    expect(
      (await servidor.pedir(
        'DELETE',
        caminho,
        quem: await servidor.pessoa(),
      )).$1,
      403,
    );
    expect(
      (await servidor.pedir(
        'POST',
        '$caminho/denuncias',
        quem: bia,
        corpo: {'motivo': 'spam'},
      )).$1,
      204,
    );
    expect((await servidor.pedir('DELETE', caminho, quem: outro)).$1, 204);
  });

  test('sem confirmar o e-mail, lê e não escreve', () async {
    final quem = google.token('ana', confirmado: false);
    expect((await servidor.pedir('GET', bar, quem: quem)).$1, 200);
    final (status, json, _) = await servidor.publicar(quem);
    expect(status, 403);
    expect((json as Map)['codigo'], 'email_nao_confirmado');
    expect(json['erro'], contains('e-mail'));
    expect(
      (await servidor.pedir('DELETE', '/v1/comentarios/x', quem: quem)).$1,
      403,
    );
  });

  test('token que não vale: 401 igual para todos, até ao ler', () async {
    final ruins = [
      google.token('ana', dados: {'aud': 'outro'}),
      google.token('ana', dados: {'exp': 1}),
      'a.b.c',
    ];
    final respostas = <String>{};
    for (final t in ruins) {
      final (status, json, _) = await servidor.publicar(t);
      expect(status, 401);
      respostas.add('$json');
      expect((await servidor.pedir('GET', bar, quem: t)).$1, 401);
    }
    expect(respostas, hasLength(1));
  });

  test('com o Google fora do ar ou sem contas, 503', () async {
    google.foraDoAr = true;
    expect((await servidor.publicar(google.token('ana'))).$1, 503);
    servidor.api = servidor.criar();
    final (status, json, _) = await servidor.publicar(google.token('ana'));
    expect(status, 503);
    expect((json as Map)['erro'], contains('desligadas'));
    // Quem não usa conta nem percebe
    expect((await servidor.publicar(await servidor.pessoa())).$1, 201);
  });

  test('cada conta tem o seu limite, e o do IP vale para todas', () async {
    Future<(int, dynamic, Response)> tentar(String uid, String ip) =>
        servidor.pedir(
          'DELETE',
          '/v1/comentarios/nada',
          quem: google.token(uid),
          ip: ip,
        );
    for (var i = 0; i < 30; i++) {
      expect((await tentar('ana', '10.1.0.$i')).$1, 404);
    }
    final (status, _, r) = await tentar('ana', '10.1.1.1');
    expect(status, 429);
    expect(r.headers['retry-after'], '3600');
    expect((await tentar('bia', '10.1.1.1')).$1, 404);
    for (var i = 0; i < 20; i++) {
      expect((await tentar('pessoa-$i', '10.2.0.1')).$1, 404);
    }
    expect((await tentar('mais-uma', '10.2.0.1')).$1, 429);
  });

  test(
    'nada da conta vai para o servidor.log, o banco ou a resposta',
    () async {
      final t = google.token('uid-da-ana');
      final (_, criado, _) = await servidor.publicar(t);
      await servidor.pedir('GET', bar, quem: t);
      await servidor.publicar('$t.x');
      final tudo = [
        ...servidor.log,
        '$criado',
        for (final c in servidor.banco.comentarios.values) c.autor,
      ].join('\n');
      for (final x in ['uid-da-ana', 'exemplo.com', t, t.split('.')[2]]) {
        expect(tudo, isNot(contains(x)));
      }
    },
  );
}
