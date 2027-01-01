import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/comentarios.dart';

const _bar = (id: 'osm-n1', ficticio: false);
const _texto = (apelido: 'Ana', texto: 'Ótimo');

void main() {
  late ComentariosFalsos servidor;
  late GuardadosFalsos guardados;
  late ProviderContainer container;
  final provider = comentariosDoLugarProvider(_bar);

  Future<ComentariosDoLugar> abrir([
    List<Comentario> todos = const [],
    int porPagina = 20,
  ]) async {
    servidor = ComentariosFalsos(todos)..porPagina = porPagina;
    guardados = GuardadosFalsos();
    container = ProviderContainer.test(
      overrides: [
        repositorioComentariosProvider.overrideWith((ref, _) => servidor),
        comentariosGuardadosProvider.overrideWithValue(guardados),
      ],
    )..listen(provider, (_, _) {});
    await pumpEventQueue();
    return container.read(provider.notifier);
  }

  EstadoComentarios estado() => container.read(provider);
  List<String> ids() => [for (final c in estado().pagina!.comentarios) c.id];

  test('carrega por partes até o fim, sem repetir', () async {
    final c = await abrir([for (var i = 0; i < 5; i++) comentario('$i')], 2);
    expect(ids(), ['0', '1']);
    expect(estado().pagina!.total, 5);
    // Um novo no topo não repete os já lidos
    servidor.todos.insert(0, comentario('novo'));
    await Future.wait([c.carregarMais(), c.carregarMais()]);
    expect(ids(), ['0', '1', '2', '3']);
    expect(estado().varias, isTrue);
    await c.carregarMais();
    expect(ids(), ['0', '1', '2', '3', '4']);
    expect(estado().pagina!.proximo, isNull);
    await c.carregarMais();
    expect(servidor.leituras, hasLength(3));
  });

  test('se o resto falhar, mantém o que já leu e tenta de novo', () async {
    final c = await abrir([for (var i = 0; i < 3; i++) comentario('$i')], 2);
    servidor.motivo = MotivoSemComentario.semConexao;
    await c.carregarMais();
    expect(ids(), ['0', '1']);
    expect(estado().falhaNoResto, isNotNull);
    servidor.motivo = null;
    await c.carregarMais();
    expect(ids(), ['0', '1', '2']);
    expect(estado().falhaNoResto, isNull);
  });

  test('sem conexão mostra a última leitura, com a hora dela', () async {
    final c = await abrir([comentario('a')]);
    final lida = guardados.paginas['osm-n1']!;
    container.invalidate(provider);
    servidor.motivo = MotivoSemComentario.semConexao;
    await pumpEventQueue();
    expect(estado().pagina, same(lida));
    expect(estado().falha, isNotNull);
    servidor.motivo = null;
    await c.carregar();
    expect(estado().falha, isNull);
  });

  test('o resultado de um envio perdido não duplica', () async {
    final c = await abrir([comentario('a')]);
    container.read(rascunhosProvider)[_bar] = 'Ótimo';
    servidor.perderResposta = true;
    expect(await c.publicar(_texto), isNotNull);
    expect(container.read(rascunhosProvider)[_bar], 'Ótimo');
    expect(await c.publicar(_texto), isNull);
    expect(servidor.chaves.toSet(), hasLength(1));
    expect(servidor.todos, hasLength(2));
    expect(estado().pagina!.total, 2);
    expect(estado().pagina!.meu!.texto, 'Ótimo');
    expect(container.read(rascunhosProvider), isEmpty);
  });

  test('reaberto o painel, o envio que já chegou conta como feito', () async {
    await abrir();
    servidor.perderResposta = true;
    await container.read(provider.notifier).publicar(_texto);
    container.invalidate(provider);
    servidor.espera = Completer();
    await pumpEventQueue();
    final envio = container.read(provider.notifier).publicar(_texto);
    servidor.espera!.complete();
    expect(await envio, isNull);
    expect(servidor.todos, hasLength(1));
  });

  test('com outro texto, é outro envio; o já publicado aparece', () async {
    final c = await abrir();
    servidor.perderResposta = true;
    await c.publicar(_texto);
    final falha = await c.publicar((apelido: 'Ana', texto: 'Outro'));
    expect((falha! as FalhaComentarios).motivo, MotivoSemComentario.jaComentou);
    expect(servidor.chaves.toSet(), hasLength(2));
    expect(estado().pagina!.meu!.texto, 'Ótimo');
  });

  test('editar, apagar e denunciar mudam só a lista', () async {
    final c = await abrir([comentario('a')]);
    await c.publicar(_texto);
    final meu = estado().pagina!.meu!;
    expect(await c.editar(meu, (apelido: 'Ana', texto: 'Mudei')), isNull);
    expect(estado().pagina!.meu!.texto, 'Mudei');
    expect(estado().pagina!.total, 2);
    expect(await c.denunciar(comentario('a'), MotivoDaDenuncia.spam), isNull);
    expect(estado().denunciados, {'a'});
    expect(await c.apagar(meu), isNull);
    expect(estado().pagina!.meu, isNull);
    expect(estado().pagina!.total, 1);
    expect(servidor.leituras, hasLength(1));
    expect(guardados.paginas['osm-n1']!.meu, isNull);
  });

  test('o oculto não entra na contagem, nem ao ser apagado', () async {
    final c = await abrir([
      comentario('meu', meu: true, oculto: true),
      comentario('a'),
    ]);
    expect(estado().pagina!.total, 1);
    expect(ids(), ['a']);
    await c.apagar(estado().pagina!.meu!);
    expect(estado().pagina!.total, 1);
  });

  test('uma leitura atrasada não desfaz o que a pessoa publicou', () async {
    final c = await abrir();
    servidor.espera = Completer();
    final leitura = c.carregar();
    final atrasada = servidor.espera!;
    servidor.espera = null;
    await c.publicar(_texto);
    atrasada.complete();
    await leitura;
    expect(estado().pagina!.meu, isNotNull);
    expect(estado().carregando, isFalse);
  });

  test('editar ou apagar o que não existe mais atualiza a lista', () async {
    final c = await abrir([comentario('meu', meu: true)]);
    final meu = estado().pagina!.meu!;
    servidor.todos.clear();
    expect(await c.editar(meu, _texto), isNotNull);
    expect(estado().pagina!.meu, isNull);
  });

  test('sem direito de apagar, o comentário continua na tela', () async {
    final c = await abrir([comentario('meu', meu: true)]);
    servidor.motivo = MotivoSemComentario.semDireito;
    expect(await c.apagar(estado().pagina!.meu!), isNotNull);
    expect(estado().pagina!.meu, isNotNull);
    expect(estado().pagina!.total, 1);
  });

  test('o que já foi publicado não volta como rascunho', () async {
    final c = await abrir();
    container.read(rascunhosProvider)[_bar] = 'Ótimo\n\n\n\nlugar ';
    servidor.todos = [comentario('meu', texto: 'Ótimo\n\nlugar', meu: true)];
    await c.carregar();
    expect(container.read(rascunhosProvider), isEmpty);
    container.read(rascunhosProvider)[_bar] = 'Outro';
    await c.carregar();
    expect(container.read(rascunhosProvider)[_bar], 'Outro');
  });

  test('a repetição conta como feita se só os espaços mudaram', () async {
    final c = await abrir();
    servidor.todos = [
      comentario('meu', apelido: 'Ana', texto: 'a\n\nb', meu: true),
    ];
    expect(await c.publicar((apelido: 'Ana', texto: 'a\n\n\n\nb')), isNull);
  });

  test('publicar quando a conexão volta atualiza a lista inteira', () async {
    final c = await abrir([comentario('a')]);
    servidor.motivo = MotivoSemComentario.semConexao;
    await c.carregar();
    servidor
      ..motivo = null
      ..todos.add(comentario('b'));
    expect(await c.publicar(_texto), isNull);
    expect(estado().falha, isNull);
    expect(estado().pagina!.total, 3);
  });

  test('denunciar o que já sumiu tira da lista', () async {
    final c = await abrir([comentario('a')]);
    servidor
      ..todos.clear()
      ..motivo = MotivoSemComentario.naoExiste;
    final falha = c.denunciar(comentario('a'), MotivoDaDenuncia.spam);
    servidor.motivo = null;
    expect(await falha, isNotNull);
    expect(ids(), isEmpty);
  });

  test('a falha acompanha o estado, sem mudar a lista', () async {
    final c = await abrir([comentario('meu', meu: true), comentario('a')]);
    final antes = estado().pagina;
    servidor.motivo = MotivoSemComentario.demais;
    expect(await c.apagar(antes!.meu!), isNotNull);
    expect(
      await c.denunciar(comentario('a'), MotivoDaDenuncia.outro),
      isNotNull,
    );
    expect(estado().pagina, same(antes));
    expect(estado().denunciados, isEmpty);
  });

  test('fechar o painel durante o envio não esconde a falha', () async {
    final c = await abrir();
    final rascunhos = container.read(rascunhosProvider)..[_bar] = 'Ótimo';
    servidor
      ..motivo = MotivoSemComentario.semConexao
      ..espera = Completer();
    final envio = c.publicar(_texto);
    container.dispose();
    servidor.espera!.complete();
    expect(await envio, isNotNull);
    expect(rascunhos[_bar], 'Ótimo');
  });

  test('a chave serve ao servidor e não se repete', () {
    final nova = ProviderContainer.test().read(novaChaveProvider);
    expect(nova(), matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(nova(), isNot(nova()));
  });
}
