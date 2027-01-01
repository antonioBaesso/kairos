import 'package:server/application/comentar.dart';
import 'package:server/application/excluir_conta.dart';
import 'package:server/application/vincular_aparelho.dart';
import 'package:server/core/result.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/autor.dart';
import 'package:server/domain/comentario.dart';
import 'package:test/test.dart';

import 'contrato_comentarios.dart';
import 'contrato_vinculos.dart';
import 'relogio_parado.dart';

/// As mesmas regras na memória e no Postgres.
void contratoDaExclusao(Banco Function() abrir) => group('exclusão:', () {
  late Banco banco;
  late RelogioParado relogio;
  late Comentar comentar;
  late IdentidadeDeAparelho aparelhos;
  late VincularAparelho vincular;
  late ExcluirConta excluir;
  late LugarComentado bar, cafe;
  late String conta;
  var n = DateTime.now().microsecondsSinceEpoch;
  var k = 0;

  setUp(() {
    banco = abrir();
    // Depois do que outras execuções deixaram no mesmo banco
    relogio = RelogioParado()..hora = DateTime.now().toUtc();
    comentar = Comentar(
      armazem: banco.armazem,
      relogio: relogio,
      novoId: sortearSegredo,
    );
    aparelhos = IdentidadeDeAparelho(
      hashes: banco.hashes,
      sortear: sortearSegredo,
      agora: relogio.agora,
    );
    vincular = VincularAparelho(
      armazem: banco.armazem,
      aparelhos: aparelhos,
      relogio: relogio,
    );
    excluir = ExcluirConta(armazem: banco.armazem, relogio: relogio);
    bar = lugar('r${n++}');
    cafe = lugar('r${n++}');
    conta = 'conta-${sortearSegredo()}';
  });

  Future<Autor> entrar() async => Autor.conta(
    conta,
    aparelhos: valor(await banco.vinculos.aparelhosDa(conta))!,
  );

  Future<(String, Autor)> aparelho() async {
    final credencial = valor(await aparelhos.registrar());
    return (credencial, valor(await aparelhos.reconhecer(credencial))!);
  }

  Future<Result<({Comentario comentario, bool novo})>> publicar(
    Autor autor,
    LugarComentado onde, {
    String? chave,
  }) => comentar.publicar(autor, onde, (
    apelido: 'Ana',
    texto: 'Bom lugar',
  ), chave: chave ?? 'chave-${k++}');

  Future<int> total(LugarComentado onde) async =>
      valor(await comentar.listar(onde, limite: 9)).total;

  test(
    'some o que a conta e os aparelhos dela escreveram, e só isso',
    () async {
      final (credencial, anonima) = await aparelho();
      final (_, outra) = await aparelho();
      valor(await publicar(anonima, bar));
      valor(await publicar(outra, bar));
      valor(await vincular.vincular(await entrar(), credencial));
      final c = valor(await publicar(await entrar(), cafe, chave: 'a'));
      final antes = await entrar();
      valor(await excluir.excluir(antes));

      expect((await total(bar), await total(cafe)), (1, 0));
      final guardado = valor(
        await banco.armazem.transacao(
          (g) async => Ok(await g.buscar(c.comentario.id)),
        ),
      )!;
      expect((guardado.apelido, guardado.texto), ('', ''));
      expect(valor(await banco.vinculos.aparelhosDa(conta)), isNull);
      // O aparelho não volta a valer sozinho
      expect(valor(await aparelhos.reconhecer(credencial)), isNull);
      expect(valor(await aparelhos.conferir(credencial)), isNull);
    },
  );

  test('repetir dá no mesmo, mesmo ao mesmo tempo', () async {
    valor(await publicar(await entrar(), bar));
    final ana = await entrar();
    final vezes = await Future.wait([
      for (var i = 0; i < 4; i++) excluir.excluir(ana),
    ]);
    expect(vezes, everyElement(isA<Ok<void>>()));
    expect(await total(bar), 0);
  });

  test('depois dela, nada mais se escreve pela conta', () async {
    final (credencial, anonima) = await aparelho();
    final c = valor(await publicar(anonima, bar)).comentario;
    final ana = await entrar();
    valor(await excluir.excluir(ana));
    for (final r in [
      await publicar(ana, cafe),
      await comentar.denunciar(ana, c.id, MotivoDaDenuncia.spam),
      await comentar.apagar(ana, c.id),
      await vincular.vincular(ana, credencial),
    ]) {
      expect(falha(r), isA<NaoReconhecido>());
    }
    // O aparelho que ela não levou segue com a dona dele
    expect(await total(bar), 1);
  });

  test('o que se escreve durante a exclusão não escapa dela', () async {
    final ana = await entrar();
    await Future.wait([
      for (var i = 0; i < 6; i++) publicar(ana, lugar('r${n + i}')),
      excluir.excluir(ana),
      for (var i = 6; i < 12; i++) publicar(ana, lugar('r${n + i}')),
    ]);
    for (var i = 0; i < 12; i++) {
      expect(await total(lugar('r${n + i}')), 0);
    }
    n += 12;
  });

  test('as denúncias continuam valendo, sem dizer de quem são', () async {
    final (_, autora) = await aparelho();
    final oculto = valor(await publicar(autora, bar)).comentario;
    final aberto = valor(await publicar(autora, cafe)).comentario;
    const spam = MotivoDaDenuncia.spam;
    // A conta e dois aparelhos dela no mesmo comentário
    for (var i = 0; i < 2; i++) {
      final (credencial, anonima) = await aparelho();
      valor(await comentar.denunciar(anonima, aberto.id, spam));
      valor(await vincular.vincular(await entrar(), credencial));
    }
    valor(await comentar.denunciar(await entrar(), oculto.id, spam));
    for (var i = 0; i < 2; i++) {
      final (_, outra) = await aparelho();
      valor(await comentar.denunciar(outra, oculto.id, spam));
    }
    expect(await total(bar), 0);
    final ids = (await entrar()).ids;
    valor(await excluir.excluir(await entrar()));

    expect(await total(bar), 0);
    await banco.armazem.transacao((g) async {
      expect(await g.contarDenuncias(oculto.id), 3);
      // Os dois aparelhos continuam valendo uma pessoa
      expect(await g.contarDenuncias(aberto.id), 1);
      expect(await g.jaDenunciou(oculto.id, ids), isFalse);
      expect(await g.jaDenunciou(aberto.id, ids), isFalse);
      return const Ok(null);
    });
  });

  test('a exclusão é esquecida quando nenhum token pode valer', () async {
    valor(await excluir.excluir(await entrar()));
    final primeira = conta;
    relogio.hora = relogio.hora.add(const Duration(days: 31));
    conta = 'conta-${sortearSegredo()}';
    valor(await excluir.excluir(await entrar()));
    expect(valor(await banco.vinculos.aparelhosDa(primeira)), isNotNull);
    expect(valor(await banco.vinculos.aparelhosDa(conta)), isNull);
  });

  test('um aparelho não é uma conta', () async {
    final (_, anonima) = await aparelho();
    expect(falha(await excluir.excluir(anonima)), isA<Proibido>());
  });
});
