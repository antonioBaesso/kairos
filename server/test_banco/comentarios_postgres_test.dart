import 'dart:io';

import 'package:server/application/comentar.dart';
import 'package:server/core/result.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/banco_postgres.dart';
import 'package:server/data/comentarios_postgres.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/comentario.dart';
import 'package:test/test.dart';

import '../test/apoio/contrato_comentarios.dart';
import '../test/apoio/contrato_exclusao.dart';
import '../test/apoio/contrato_vinculos.dart';

/// Precisa de um Postgres de verdade, só para testes, em `DATABASE_URL`:
/// `DATABASE_URL=postgres://... dart test test_banco`. Fica fora de `test/`
/// porque a verificação do projeto roda sem banco.
void main() {
  final url = Platform.environment['DATABASE_URL'] ?? '';
  final log = <String>[];
  late BancoPostgres banco;

  BancoPostgres abrir([String? outra]) =>
      BancoPostgres.abrir(outra ?? url, log.add) ??
      fail('defina DATABASE_URL com o endereço de um Postgres de teste');

  setUp(() => banco = abrir());
  tearDown(() => banco.fechar());

  group('no Postgres', () {
    contratoDosComentarios(() async => ComentariosPostgres(banco));
    Banco guardados() {
      final g = ComentariosPostgres(banco);
      return (armazem: g, hashes: g, vinculos: g);
    }

    contratoDosVinculos(guardados);
    contratoDaExclusao(guardados);
  });

  Comentar comentar(BancoPostgres banco) => Comentar(
    armazem: ComentariosPostgres(banco),
    relogio: RelogioQueAnda(),
    novoId: sortearSegredo,
  );

  IdentidadeDeAparelho identidade(BancoPostgres banco) => IdentidadeDeAparelho(
    hashes: ComentariosPostgres(banco),
    sortear: sortearSegredo,
    agora: () => DateTime.utc(2027),
  );

  test('reiniciar o servidor preserva tudo', () async {
    final bar = lugar('n${DateTime.now().microsecondsSinceEpoch}');
    final credenciais = [
      for (var i = 0; i < 4; i++) valor(await identidade(banco).registrar()),
    ];
    final [ana, bia, caio, davi] = [
      for (final c in credenciais)
        valor(await identidade(banco).reconhecer(c))!,
    ];
    final c = valor(
      await comentar(banco)
          .publicar(ana, bar, (apelido: 'Ana', texto: 'Oi'), chave: 'k'),
    ).comentario;
    for (final a in [bia, caio]) {
      valor(await comentar(banco).denunciar(a, c.id, MotivoDaDenuncia.spam));
    }
    await banco.fechar();

    banco = abrir();
    expect(
      valor(await identidade(banco).reconhecer(credenciais.first))!.id,
      ana.id,
    );
    expect(valor(await comentar(banco).listar(bar, limite: 9)).total, 1);
    // As duas denúncias de antes ainda contam
    valor(await comentar(banco).denunciar(davi, c.id, MotivoDaDenuncia.spam));
    expect(valor(await comentar(banco).listar(bar, limite: 9)).total, 0);
  });

  test('banco fora do ar vira falha tratada, sem vazar o endereço', () async {
    log.clear();
    final fora = abrir(
      'postgres://kairos:senha-secreta@127.0.0.1:1/k?sslmode=disable',
    );
    addTearDown(fora.fechar);
    final r = await comentar(fora).listar(lugar('n1'), limite: 1);
    expect(falha(r), isA<ComentariosIndisponiveis>());
    expect(log, hasLength(1));
    expect(log.single, isNot(contains('senha-secreta')));
  });

  test('duas cópias do servidor criam as tabelas juntas', () async {
    final outra = abrir();
    addTearDown(outra.fechar);
    final rs = await Future.wait([
      for (final b in [banco, outra])
        comentar(b).listar(lugar('n1'), limite: 1),
    ]);
    expect(rs, everyElement(isA<Ok<Object?>>()));
  });
}
