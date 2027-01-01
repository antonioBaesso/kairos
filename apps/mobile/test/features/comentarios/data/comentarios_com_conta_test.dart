import 'package:flutter_test/flutter_test.dart';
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
    expect(motivo(await s.ler('osm-n1')), MotivoSemComentario.semConexao);
    expect(servidor.pedidos, isEmpty);
    expect(conta.dentro, isTrue);
  });
}
