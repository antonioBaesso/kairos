import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';

import '../../../apoio/servidor_de_comentarios.dart';

void main() {
  late ServidorDeComentarios servidor;
  late ContaFalsa conta;
  setUp(() {
    servidor = ServidorDeComentarios();
    conta = ContaFalsa();
    servidor.cofre.dentro = 'do-aparelho';
  });
  List<String?> provas() => [
    for (final p in servidor.pedidos) p.headers['authorization'],
  ];
  final pagina = {
    'total': 0,
    'comentarios': <Object>[],
    'proximo': null,
    'meu': null,
  };

  test('tudo vai pela conta, e o segredo do aparelho fica', () async {
    final s = servidor.abrir(
      (p) => p.method == 'GET' ? resposta(pagina) : resposta(comentarioNoJson),
      conta: conta,
    );
    await s.ler('osm-n1');
    await s.publicar('osm-n1', textoPublico, chave: 'k');
    await s.editar('c1', textoPublico);
    await s.apagar('c1');
    await s.denunciar('c1', MotivoDaDenuncia.spam);
    expect(provas(), List.filled(5, 'Bearer conta0'));
    expect(servidor.cofre.dentro, 'do-aparelho');
    expect(
      servidor.pedidos
          .map((p) => '${p.url}${p.body}')
          .where((t) => t.contains('conta')),
      isEmpty,
    );
  });

  test('token recusado é renovado uma vez, e o pedido segue', () async {
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == 'Bearer conta1'
          ? resposta(comentarioNoJson)
          : resposta({}, 401),
      conta: conta,
    );
    expect(await s.publicar('osm-n1', textoPublico, chave: 'k'), isA<Ok>());
    expect(provas(), ['Bearer conta0', 'Bearer conta1']);
    expect(
      {for (final p in servidor.pedidos) p.headers['idempotency-key']},
      {'k'},
    );
    expect(conta.dentro, isTrue);
  });

  test('recusado de novo, sai da conta e para', () async {
    final s = servidor.abrir((_) => resposta({}, 401), conta: conta);
    expect(
      motivo(await s.publicar('osm-n1', textoPublico, chave: 'k')),
      MotivoSemComentario.sessaoTerminou,
    );
    expect(servidor.pedidos, hasLength(2));
    expect(conta.dentro, isFalse);
    // Não escreve pelo aparelho sem a pessoa saber
    expect(servidor.cofre.dentro, 'do-aparelho');
  });

  test('e-mail por confirmar: confere com um token novo antes', () async {
    var confirmado = false;
    final s = servidor.abrir(
      (p) => confirmado && p.headers['authorization'] != 'Bearer conta0'
          ? resposta(comentarioNoJson)
          : resposta({'erro': 'x', 'codigo': 'email_nao_confirmado'}, 403),
      conta: conta,
    );
    expect(
      motivo(await s.editar('c1', textoPublico)),
      MotivoSemComentario.emailNaoConfirmado,
    );
    expect(servidor.pedidos, hasLength(2));
    expect(conta.dentro, isTrue);
    confirmado = true;
    expect(await s.editar('c1', textoPublico), isA<Ok>());
  });

  test('ao ler, a sessão vencida não esconde os comentários', () async {
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == null
          ? resposta(pagina)
          : resposta({}, 401),
      conta: conta,
    );
    expect(await s.ler('osm-n1'), isA<Ok>());
    expect(provas(), ['Bearer conta0', 'Bearer conta1', null]);
  });

  test('contas desligadas no servidor: lê, mas não escreve', () async {
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == null
          ? resposta(pagina)
          : resposta({}, 503),
      conta: conta,
    );
    expect(await s.ler('osm-n1'), isA<Ok>());
    expect(motivo(await s.apagar('c1')), MotivoSemComentario.foraDoAr);
    expect(conta.dentro, isTrue);
  });

  test('sem conexão para o token, nada sai em nome do aparelho', () async {
    conta.motivo = MotivoSemComentario.semConexao;
    final s = servidor.abrir((_) => resposta(comentarioNoJson), conta: conta);
    expect(
      motivo(await s.publicar('osm-n1', textoPublico, chave: 'k')),
      MotivoSemComentario.semConexao,
    );
    expect(servidor.pedidos, isEmpty);
    expect(conta.dentro, isTrue);
  });

  test('ler não depende do provedor de contas', () async {
    for (final falha in [
      MotivoSemComentario.semConexao,
      MotivoSemComentario.demais,
    ]) {
      conta.motivo = falha;
      servidor.pedidos.clear();
      final s = servidor.abrir((_) => resposta(pagina), conta: conta);
      expect(await s.ler('osm-n1'), isA<Ok>());
      expect(provas(), [null]);
    }
  });

  test('a credencial do aparelho vai junto, à parte, só se houver', () async {
    final s = servidor.abrir(
      (p) => p.method == 'GET' ? resposta(pagina) : resposta(comentarioNoJson),
      conta: conta,
    );
    await s.ler('osm-n1');
    await s.editar('c1', textoPublico);
    servidor.cofre.dentro = null;
    await s.editar('c1', textoPublico);
    conta.dentro = false;
    servidor.cofre.dentro = 'do-aparelho';
    await s.editar('c1', textoPublico);
    expect(
      [for (final p in servidor.pedidos) p.headers['x-aparelho']],
      ['do-aparelho', 'do-aparelho', null, null],
    );
  });

  test('exclusão pela metade: diz o que fazer, sem sair da conta', () async {
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == null
          ? resposta(pagina)
          : resposta({'erro': 'x', 'codigo': 'conta_excluida'}, 401),
      conta: conta,
    );
    expect(
      motivo(await s.publicar('osm-n1', textoPublico, chave: 'k')),
      MotivoSemComentario.contaExcluida,
    );
    expect(await s.ler('osm-n1'), isA<Ok>());
    expect(conta.dentro, isTrue);
  });

  group('levar para a conta', () {
    test('sabe quantos há, sem criar identidade', () async {
      final s = servidor.abrir((_) => resposta({'comentarios': 3}));
      expect(await s.noAparelho(), const Ok(3));
      expect(
        servidor.pedidos.single.headers['authorization'],
        'Bearer do-aparelho',
      );
      servidor.cofre.dentro = null;
      expect(await s.noAparelho(), const Ok(0));
      expect(servidor.pedidos, hasLength(1));
      // O vínculo deu certo antes, e a resposta se perdeu
      servidor.cofre.dentro = 'do-aparelho';
      final levado = servidor.abrir((_) => resposta({}, 401));
      expect(await levado.noAparelho(), const Ok(0));
    });

    test('manda a credencial no corpo e só então a esquece', () async {
      final s = servidor.abrir(
        (_) => resposta({'comentarios': 2}),
        conta: conta,
      );
      expect(await s.levarParaConta(), const Ok(2));
      final pedido = servidor.pedidos.single;
      expect(pedido.url.path, endsWith('/v1/conta/aparelhos'));
      expect(pedido.headers['authorization'], 'Bearer conta0');
      expect(jsonDecode(pedido.body), {'credencial': 'do-aparelho'});
      expect(servidor.cofre.dentro, isNull);
      expect(await s.levarParaConta(), const Ok(0));
    });

    test('se falhar, a credencial fica para tentar de novo', () async {
      for (final (status, esperado) in [
        (503, MotivoSemComentario.foraDoAr),
        (409, MotivoSemComentario.foraDoAr),
        (429, MotivoSemComentario.demais),
        (401, MotivoSemComentario.sessaoTerminou),
      ]) {
        final s = servidor.abrir((_) => resposta({}, status), conta: conta);
        expect(motivo(await s.levarParaConta()), esperado);
        expect(servidor.cofre.dentro, 'do-aparelho');
      }
      final caiu = servidor.abrir((_) => resposta({}));
      expect(
        motivo(await caiu.levarParaConta()),
        MotivoSemComentario.sessaoTerminou,
      );
      expect(servidor.cofre.dentro, 'do-aparelho');
    });
  });

  test('lê mais de um comentário da pessoa no mesmo lugar', () async {
    final s = servidor.abrir(
      (_) => resposta({
        ...pagina,
        'total': 2,
        'meu': comentarioNoJson,
        'meus': [
          comentarioNoJson,
          {...comentarioNoJson, 'id': 'c2'},
        ],
      }),
      conta: conta,
    );
    final lida = (await s.ler('osm-n1') as Ok<PaginaDeComentarios>).valor;
    expect([for (final c in lida.meus) c.id], ['c1', 'c2']);
  });

  test('apagar os da conta renova o token se a senha é de antes', () async {
    final s = servidor.abrir(
      (p) => p.headers['authorization'] == 'Bearer conta0'
          ? resposta({'erro': 'x', 'codigo': 'senha_necessaria'}, 403)
          : http.Response('', 204),
      conta: conta,
    );
    expect(await s.apagarOsDaConta(), isA<Ok<void>>());
    expect(
      [for (final p in servidor.pedidos) '${p.method} ${p.url.path}'],
      ['DELETE /kairos/v1/conta', 'DELETE /kairos/v1/conta'],
    );
    final sempre = servidor.abrir(
      (_) => resposta({'erro': 'x', 'codigo': 'senha_necessaria'}, 403),
      conta: conta,
    );
    expect(
      motivo(await sempre.apagarOsDaConta()),
      MotivoSemComentario.sessaoTerminou,
    );
    expect(conta.dentro, isTrue);
  });
}
