import 'package:server/application/comentar.dart';
import 'package:server/core/relogio.dart';
import 'package:server/core/result.dart';
import 'package:server/core/segredo.dart';
import 'package:server/domain/armazem_comentarios.dart';
import 'package:server/domain/autor.dart';
import 'package:server/domain/comentario.dart';
import 'package:test/test.dart';

class RelogioQueAnda implements Relogio {
  DateTime hora = DateTime.utc(2027, 1, 1, 12);

  @override
  DateTime agora() => hora = hora.add(const Duration(seconds: 1));
}

class _RelogioParado implements Relogio {
  @override
  DateTime agora() => DateTime.utc(2027, 1, 1, 12);
}

T valor<T>(Result<T> r) => switch (r) {
  Ok(:final valor) => valor,
  Erro(:final falha) => fail('${falha.runtimeType}: ${falha.mensagem}'),
};

Falha falha<T>(Result<T> r) => switch (r) {
  Ok() => fail('devia falhar'),
  Erro(:final falha) => falha,
};

LugarComentado lugar(String id) => valor(LugarComentado.ler('osm', id));

/// As mesmas regras, seja qual for o armazém. Ids sorteados para valer também
/// num banco que já tem dados.
void contratoDosComentarios(Future<ArmazemDeComentarios> Function() abrir) {
  late ArmazemDeComentarios armazem;
  late Comentar comentar;
  late Autor ana, bia, caio, davi;
  late LugarComentado bar;
  var n = DateTime.now().microsecondsSinceEpoch;

  setUp(() async {
    armazem = await abrir();
    comentar = Comentar(
      armazem: armazem,
      relogio: RelogioQueAnda(),
      novoId: sortearSegredo,
    );
    [ana, bia, caio, davi] = [
      for (var i = 0; i < 4; i++) Autor(sortearSegredo()),
    ];
    bar = lugar('n${n++}');
  });

  Future<Result<({Comentario comentario, bool novo})>> publicar(
    Autor autor, {
    String texto = 'Bom lugar',
    String apelido = 'Alguém',
    String chave = 'chave-1',
    LugarComentado? onde,
  }) => comentar.publicar(autor, onde ?? bar, (
    apelido: apelido,
    texto: texto,
  ), chave: chave);

  Future<PaginaDeComentarios> ler({Autor? autor, String? depoisDe}) async =>
      valor(
        await comentar.listar(bar, limite: 2, autor: autor, depoisDe: depoisDe),
      );

  test('publica e lê, com acento, emoji, aspas e quebra de linha', () async {
    const texto = "Ótimo! 🎉 D'Ávila \"10\"\n@id ; DROP TABLE";
    final c = valor(await publicar(ana, texto: texto)).comentario;
    final pagina = await ler();
    expect(pagina.total, 1);
    expect(pagina.comentarios.single.id, c.id);
    expect(pagina.comentarios.single.texto, texto);
    expect(pagina.comentarios.single.criadoEm, c.criadoEm);
    expect(pagina.comentarios.single.editadoEm, isNull);
    expect(pagina.meus, isEmpty);
    expect((await ler(autor: ana)).meus.single.id, c.id);
  });

  test('lista por partes, do mais novo ao mais antigo, sem repetir', () async {
    final ids = [
      for (final a in [ana, bia, caio, davi])
        valor(await publicar(a)).comentario.id,
    ];
    final primeira = await ler();
    expect([for (final c in primeira.comentarios) c.id], [ids[3], ids[2]]);
    expect(primeira.total, 4);
    // Um que saiu entre as páginas não atrapalha
    valor(await comentar.apagar(caio, ids[2]));
    final segunda = await ler(depoisDe: primeira.proximo);
    expect([for (final c in segunda.comentarios) c.id], [ids[1], ids[0]]);
    expect(segunda.proximo, isNull);
    expect((await ler(depoisDe: 'nenhum')).comentarios, isEmpty);
    expect((await ler(depoisDe: '\u0000')).comentarios, isEmpty);
  });

  test('com a mesma hora, a lista também não repete nem pula', () async {
    final parado = Comentar(
      armazem: armazem,
      relogio: _RelogioParado(),
      novoId: sortearSegredo,
    );
    final ids = {
      for (final a in [ana, bia, caio, davi])
        valor(
          await parado.publicar(a, bar, (
            apelido: 'Oi',
            texto: 'Oi',
          ), chave: 'k'),
        ).comentario.id,
    };
    final primeira = await ler();
    final segunda = await ler(depoisDe: primeira.proximo);
    expect({
      for (final c in [...primeira.comentarios, ...segunda.comentarios]) c.id,
    }, ids);
  });

  test('um por pessoa e lugar; apagado, dá para publicar outro', () async {
    final c = valor(await publicar(ana)).comentario;
    expect(falha(await publicar(ana, chave: 'chave-2')), isA<Conflito>());
    valor(await publicar(ana, chave: 'chave-3', onde: lugar('n${n++}')));
    valor(await comentar.apagar(ana, c.id));
    expect((await ler(autor: ana)).meus, isEmpty);
    valor(await publicar(ana, chave: 'chave-4'));
    expect((await ler()).total, 1);
  });

  test('envio repetido não duplica, nem ao mesmo tempo', () async {
    final envios = await Future.wait([
      for (var i = 0; i < 4; i++) publicar(ana),
    ]);
    final ids = {for (final e in envios) valor(e).comentario.id};
    expect(ids, hasLength(1));
    expect(envios.where((e) => valor(e).novo), hasLength(1));
    expect((await ler()).total, 1);

    // A mesma chave com outro texto é outro envio
    expect(falha(await publicar(ana, texto: 'Outro')), isA<Conflito>());
    valor(await comentar.apagar(ana, ids.single));
    expect(falha(await publicar(ana)), isA<Conflito>());
    expect((await ler()).total, 0);
  });

  test('só quem escreveu edita ou apaga', () async {
    final c = valor(await publicar(ana)).comentario;
    const novo = (apelido: 'Ana', texto: 'Mudei de ideia');
    expect(falha(await comentar.editar(bia, c.id, novo)), isA<Proibido>());
    expect(falha(await comentar.apagar(bia, c.id)), isA<Proibido>());
    final editado = valor(await comentar.editar(ana, c.id, novo));
    expect(editado.editadoEm!.isAfter(c.criadoEm), isTrue);
    final lido = (await ler()).comentarios.single;
    expect((lido.apelido, lido.texto), ('Ana', 'Mudei de ideia'));
    expect(lido.editadoEm, editado.editadoEm);
    expect(lido.criadoEm, c.criadoEm);

    valor(await comentar.apagar(ana, c.id));
    valor(await comentar.apagar(ana, c.id));
    expect((await ler()).total, 0);
    expect(falha(await comentar.editar(ana, c.id, novo)), isA<NaoEncontrado>());
    expect(falha(await comentar.apagar(ana, 'nada')), isA<NaoEncontrado>());
  });

  test('três pessoas ocultam; a mesma três vezes, não', () async {
    final c = valor(await publicar(ana)).comentario;
    const spam = MotivoDaDenuncia.spam;
    expect(
      falha(await comentar.denunciar(ana, c.id, spam)),
      isA<PedidoInvalido>(),
    );
    for (var i = 0; i < 3; i++) {
      valor(await comentar.denunciar(bia, c.id, spam));
    }
    valor(await comentar.denunciar(caio, c.id, MotivoDaDenuncia.falso));
    expect((await ler()).total, 1);
    valor(await comentar.denunciar(davi, c.id, spam));
    final pagina = await ler(autor: ana);
    expect(pagina.total, 0);
    expect(pagina.comentarios, isEmpty);
    expect(pagina.meus.single.estado, EstadoDoComentario.oculto);

    final oculto = valor(await comentar.ocultos())
        .singleWhere((o) => o.comentario.id == c.id);
    expect(oculto.motivos, {spam: 2, MotivoDaDenuncia.falso: 1});
    // Editar não traz de volta o que foi ocultado
    valor(await comentar.editar(ana, c.id, (apelido: 'Ana', texto: 'Oi')));
    expect((await ler()).total, 0);
  });

  test('denúncias ao mesmo tempo também ocultam', () async {
    final c = valor(await publicar(ana)).comentario;
    await Future.wait([
      for (final a in [bia, caio, davi])
        comentar.denunciar(a, c.id, MotivoDaDenuncia.ofensivo),
    ]);
    expect((await ler()).total, 0);
  });

  test('a moderação oculta, restaura e apaga', () async {
    final c = valor(await publicar(ana)).comentario;
    for (final a in [bia, caio, davi]) {
      valor(await comentar.denunciar(a, c.id, MotivoDaDenuncia.outro));
    }
    valor(await comentar.moderar(c.id, Moderacao.restaurar));
    expect((await ler()).total, 1);
    // As denúncias já vistas não contam de novo
    valor(
      await comentar.denunciar(
        Autor(sortearSegredo()),
        c.id,
        MotivoDaDenuncia.outro,
      ),
    );
    valor(await comentar.denunciar(bia, c.id, MotivoDaDenuncia.outro));
    expect((await ler()).total, 1);

    // Com outro texto, quem já denunciou pode denunciar de novo
    valor(await comentar.editar(ana, c.id, (apelido: 'Ana', texto: 'Pior')));
    for (final a in [bia, caio]) {
      valor(await comentar.denunciar(a, c.id, MotivoDaDenuncia.outro));
    }
    expect((await ler()).total, 0);
    valor(await comentar.moderar(c.id, Moderacao.restaurar));

    valor(await comentar.moderar(c.id, Moderacao.ocultar));
    expect((await ler()).total, 0);
    valor(await comentar.moderar(c.id, Moderacao.apagar));
    expect((await ler(autor: ana)).meus, isEmpty);
    expect(
      falha(await comentar.moderar(c.id, Moderacao.restaurar)),
      isA<NaoEncontrado>(),
    );
    expect(
      falha(await comentar.denunciar(bia, c.id, MotivoDaDenuncia.outro)),
      isA<NaoEncontrado>(),
    );
  });
}
