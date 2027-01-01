import 'package:server/application/comentar.dart';
import 'package:server/application/vincular_aparelho.dart';
import 'package:server/core/result.dart';
import 'package:server/core/segredo.dart';
import 'package:server/data/identidade_de_aparelho.dart';
import 'package:server/domain/armazem_comentarios.dart';
import 'package:server/domain/autor.dart';
import 'package:server/domain/comentario.dart';
import 'package:server/domain/vinculos.dart';
import 'package:test/test.dart';

import 'contrato_comentarios.dart';

typedef Banco = ({
  ArmazemDeComentarios armazem,
  HashesDeAparelhos hashes,
  Vinculos vinculos,
});

/// As mesmas regras na memória e no Postgres.
void contratoDosVinculos(Banco Function() abrir) => group('vínculo:', () {
  late Banco banco;
  late Comentar comentar;
  late IdentidadeDeAparelho aparelhos;
  late VincularAparelho vincular;
  late LugarComentado bar;
  late String conta;
  var n = DateTime.now().microsecondsSinceEpoch;
  var k = 0;

  setUp(() {
    banco = abrir();
    final relogio = RelogioQueAnda();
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
    bar = lugar('w${n++}');
    conta = 'conta-${sortearSegredo()}';
  });

  Future<Autor> entrar([String? id]) async => Autor.conta(
    id ?? conta,
    aparelhos: valor(await banco.vinculos.aparelhosDa(id ?? conta))!,
  );

  Future<(String, Autor)> aparelho() async {
    final credencial = valor(await aparelhos.registrar());
    return (credencial, valor(await aparelhos.reconhecer(credencial))!);
  }

  Future<Result<({Comentario comentario, bool novo})>> publicar(
    Autor autor, {
    String texto = 'Bom lugar',
    String? chave,
    LugarComentado? onde,
  }) => comentar.publicar(autor, onde ?? bar, (
    apelido: 'Ana',
    texto: texto,
  ), chave: chave ?? 'chave-${k++}');

  test('a conta cuida do que o aparelho escreveu, e só ela', () async {
    final (credencial, anonima) = await aparelho();
    final c = valor(await publicar(anonima)).comentario;
    expect(valor(await vincular.contar(credencial)), 1);
    expect(valor(await vincular.vincular(await entrar(), credencial)), 1);

    final ana = await entrar();
    final pagina = valor(await comentar.listar(bar, limite: 9, autor: ana));
    expect(pagina.meus.single.id, c.id);
    expect(
      (pagina.meus.single.criadoEm, pagina.meus.single.texto),
      (c.criadoEm, c.texto),
    );
    const novo = (apelido: 'Ana', texto: 'Mudei');
    expect(valor(await comentar.editar(ana, c.id, novo)).texto, 'Mudei');

    expect(valor(await aparelhos.reconhecer(credencial)), isNull);
    expect(falha(await vincular.contar(credencial)), isA<NaoReconhecido>());
    valor(await comentar.apagar(ana, c.id));
  });

  test('repetir dá no mesmo, e outra conta não leva', () async {
    final (credencial, anonima) = await aparelho();
    valor(await publicar(anonima));
    final ana = await entrar();
    final vezes = await Future.wait([
      for (var i = 0; i < 4; i++) vincular.vincular(ana, credencial),
    ]);
    expect(vezes.map(valor), everyElement(1));
    expect(valor(await banco.vinculos.aparelhosDa(conta)), hasLength(1));
    final outra = await entrar('conta-${sortearSegredo()}');
    expect(falha(await vincular.vincular(outra, credencial)), isA<Conflito>());
    expect(valor(await comentar.listar(bar, limite: 9)).total, 1);
  });

  test('duas contas ao mesmo tempo: uma só leva', () async {
    final (credencial, _) = await aparelho();
    final rs = await Future.wait([
      for (var i = 0; i < 4; i++)
        vincular.vincular(Autor.conta('$conta-$i'), credencial),
    ]);
    expect(rs.whereType<Ok<int>>(), hasLength(1));
  });

  test('dois no mesmo lugar ficam, e não entra um terceiro', () async {
    final (credencial, anonima) = await aparelho();
    final antigo = valor(await publicar(anonima, texto: 'Um')).comentario;
    final daConta = valor(await publicar(await entrar(), texto: 'Dois'));
    valor(await vincular.vincular(await entrar(), credencial));
    final ana = await entrar();
    final pagina = valor(await comentar.listar(bar, limite: 9, autor: ana));
    expect(pagina.total, 2);
    expect([for (final c in pagina.meus) c.texto], ['Dois', 'Um']);
    for (final c in pagina.meus) {
      valor(await comentar.editar(ana, c.id, (apelido: 'Ana', texto: 'Oi')));
    }
    valor(await comentar.apagar(ana, daConta.comentario.id));
    // Ainda há o antigo
    expect(falha(await publicar(ana, texto: 'Três')), isA<Conflito>());
    valor(await comentar.apagar(ana, antigo.id));
    valor(await publicar(ana, texto: 'Três'));
  });

  test('o envio do aparelho repetido pela conta não duplica', () async {
    final (credencial, anonima) = await aparelho();
    final c = valor(await publicar(anonima, chave: 'a')).comentario;
    valor(await vincular.vincular(await entrar(), credencial));
    final de = valor(await publicar(await entrar(), chave: 'a'));
    expect((de.comentario.id, de.novo), (c.id, false));
  });

  test('a conta e os aparelhos dela denunciam uma vez só', () async {
    final (_, autora) = await aparelho();
    final c = valor(await publicar(autora)).comentario;
    Future<Result<void>> denunciar(Autor quem) =>
        comentar.denunciar(quem, c.id, MotivoDaDenuncia.spam);
    Future<int> total() async =>
        valor(await comentar.listar(bar, limite: 9)).total;

    // Dois aparelhos e a conta denunciam antes de serem a mesma pessoa
    final (um, a1) = await aparelho();
    final (dois, a2) = await aparelho();
    valor(await denunciar(a1));
    valor(await vincular.vincular(await entrar(), um));
    valor(await denunciar(await entrar()));
    valor(await denunciar(a2));
    valor(await vincular.vincular(await entrar(), dois));
    final (_, outra) = await aparelho();
    valor(await denunciar(outra));
    expect(await total(), 1);
    final (_, mais) = await aparelho();
    valor(await denunciar(mais));
    expect(await total(), 0);
  });

  test('ninguém denuncia o que o próprio aparelho escreveu', () async {
    final (credencial, anonima) = await aparelho();
    final c = valor(await publicar(anonima)).comentario;
    valor(await vincular.vincular(await entrar(), credencial));
    expect(
      falha(
        await comentar.denunciar(await entrar(), c.id, MotivoDaDenuncia.falso),
      ),
      isA<PedidoInvalido>(),
    );
  });

  test('só conta leva, e só com a credencial certa', () async {
    final (credencial, anonima) = await aparelho();
    expect(
      falha(await vincular.vincular(anonima, credencial)),
      isA<Proibido>(),
    );
    final [id, _] = credencial.split('.');
    for (final errada in ['', '$id.${'0' * 64}', '${'0' * 64}.${'0' * 64}']) {
      expect(
        falha(await vincular.vincular(await entrar(), errada)),
        isA<NaoEncontrado>(),
      );
    }
    expect(valor(await aparelhos.reconhecer(credencial))!.id, anonima.id);
  });
});
