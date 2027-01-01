import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/tema/tema.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/comentarios/presentation/secao_comentarios.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/comentarios.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';

const _bar = PontoInteresse(
  id: 'osm-n1',
  nome: 'Bar Real',
  categoria: Categoria.bar,
  local: ondeEstou,
);

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    if (alvo.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
    }
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<GuardadosFalsos> abrir(
    WidgetTester tester,
    ComentariosFalsos comentarios, {
    String? apelido,
    Locale lingua = const Locale('pt', 'BR'),
  }) async {
    final guardados = GuardadosFalsos(nome: apelido);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([_bar]),
      comentarios: comentarios,
      comentariosGuardados: guardados,
      lingua: lingua,
    );
    await tocar(tester, find.text('Bar Real'));
    return guardados;
  }

  Finder campo(String rotulo) => find.widgetWithText(TextField, rotulo);
  const rotuloApelido = 'Apelido';
  FilledButton botao(WidgetTester tester, String texto) =>
      tester.widget(find.widgetWithText(FilledButton, texto));

  testWidgets('carregando, vazio, e o convite para ser o primeiro', (
    tester,
  ) async {
    final servidor = ComentariosFalsos()..espera = Completer();
    await abrir(tester, servidor);
    expect(find.text('Carregando comentários…'), findsOneWidget);
    expect(find.text('Escrever um comentário'), findsNothing);
    servidor.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Comentários (0)'), findsOneWidget);
    expect(find.textContaining('Ainda não há comentários'), findsOneWidget);
    expect(find.text('Demonstração'), findsNothing);
  });

  testWidgets('erro sem nada guardado, e tentar de novo', (tester) async {
    final servidor = ComentariosFalsos([comentario('a')])
      ..motivo = MotivoSemComentario.foraDoAr;
    await abrir(tester, servidor);
    expect(find.text('Os comentários estão fora do ar agora.'), findsOneWidget);
    servidor.motivo = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(find.text('Texto a'), findsOneWidget);
    expect(find.text('Os comentários estão fora do ar agora.'), findsNothing);
  });

  testWidgets('sem conexão mostra o que foi lido, e quando', (tester) async {
    final servidor = ComentariosFalsos([comentario('a')]);
    final guardados = await abrir(tester, servidor);
    expect(guardados.paginas, contains('osm-n1'));
    await tocar(tester, find.byTooltip('Fechar').last);
    servidor.motivo = MotivoSemComentario.semConexao;
    await tocar(tester, find.text('Bar Real'));
    expect(find.text('Texto a'), findsOneWidget);
    expect(find.textContaining('Sem conexão com o servidor'), findsOneWidget);
    expect(
      find.textContaining('Mostrando o que foi guardado em 27/12/2026 às'),
      findsOneWidget,
    );
  });

  testWidgets('mostra por partes até o fim da lista', (tester) async {
    final servidor = ComentariosFalsos([
      for (var i = 0; i < 3; i++) comentario('$i'),
    ])..porPagina = 2;
    await abrir(tester, servidor);
    expect(find.text('Comentários (3)'), findsOneWidget);
    expect(find.text('Texto 2'), findsNothing);
    servidor.motivo = MotivoSemComentario.semConexao;
    await tocar(tester, find.text('Mostrar mais comentários'));
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    servidor.motivo = null;
    await tocar(tester, find.text('Mostrar mais comentários'));
    expect(find.text('Texto 2'), findsOneWidget);
    expect(find.text('Mostrar mais comentários'), findsNothing);
    expect(find.text('Você viu todos os comentários.'), findsOneWidget);
  });

  testWidgets('a primeira vez pede apelido e regras; a falha mantém o texto', (
    tester,
  ) async {
    final servidor = ComentariosFalsos([comentario('a')]);
    final guardados = await abrir(tester, servidor);
    await tocar(tester, find.text('Escrever um comentário'));
    expect(find.textContaining('serão públicos'), findsOneWidget);
    await tester.enterText(campo('Comentário'), 'Ótimo lugar');
    await tester.enterText(campo(rotuloApelido), 'Ana');
    await tester.pump();
    expect(botao(tester, 'Publicar').onPressed, isNull);
    await tocar(tester, find.byType(Checkbox));

    servidor.perderResposta = true;
    await tocar(tester, find.text('Publicar'));
    expect(find.textContaining('Sem conexão com o servidor'), findsOneWidget);
    expect(find.text('Ótimo lugar'), findsOneWidget);
    // Fechar e voltar também não perde o que foi escrito
    await tocar(tester, find.text('Cancelar'));
    await tocar(tester, find.text('Escrever um comentário'));
    expect(find.text('Ótimo lugar'), findsOneWidget);
    await tester.enterText(campo(rotuloApelido), 'Ana');
    await tocar(tester, find.byType(Checkbox));
    await tocar(tester, find.text('Publicar'));

    expect(find.text('Comentários (2)'), findsOneWidget);
    expect(find.text('Ana (você)'), findsOneWidget);
    expect(servidor.todos, hasLength(2));
    expect(guardados.nome, 'Ana');
    // Só a lista mudou: nada foi lido de novo
    expect(servidor.leituras, hasLength(1));
  });

  testWidgets('da segunda vez não pede de novo; tocar duas vezes envia uma', (
    tester,
  ) async {
    final servidor = ComentariosFalsos();
    await abrir(tester, servidor, apelido: 'Ana');
    await tocar(tester, find.text('Escrever um comentário'));
    expect(find.text('Assinado como Ana'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    await tester.enterText(campo('Comentário'), 'a' * 501);
    await tester.pump();
    expect(find.text('O comentário está longo demais.'), findsOneWidget);
    expect(botao(tester, 'Publicar').onPressed, isNull);
    await tester.enterText(campo('Comentário'), 'Bom');
    await tester.pumpAndSettle();
    servidor.espera = Completer();
    await tester.tap(find.text('Publicar'));
    await tester.pump();
    await tester.tap(find.text('Enviando…'));
    // O que fosse digitado agora se perderia
    expect(tester.widget<TextField>(campo('Comentário')).readOnly, isTrue);
    servidor.espera!.complete();
    await tester.pumpAndSettle();
    expect(servidor.chaves, hasLength(1));
    expect(find.text('Comentários (1)'), findsOneWidget);
  });

  testWidgets('editar muda a lista; cancelar não salva', (tester) async {
    final servidor = ComentariosFalsos([
      comentario('meu', apelido: 'Ana', texto: 'Antes', meu: true),
    ]);
    await abrir(tester, servidor);
    expect(find.text('Escrever um comentário'), findsNothing);
    await tocar(tester, find.text('Editar'));
    await tester.enterText(campo('Comentário'), 'Desisti');
    await tocar(tester, find.text('Cancelar'));
    expect(find.text('Antes'), findsOneWidget);
    expect(servidor.todos.single.texto, 'Antes');
    await tocar(tester, find.text('Editar'));
    expect(find.text('Desisti'), findsNothing);
    await tester.enterText(campo('Comentário'), 'Depois');
    await tocar(tester, find.text('Salvar'));
    expect(find.text('Depois'), findsOneWidget);
    expect(find.textContaining(', editado'), findsOneWidget);
    expect(servidor.leituras, hasLength(1));
  });

  testWidgets('apagar confirma antes; a falha aparece no comentário', (
    tester,
  ) async {
    final servidor = ComentariosFalsos([
      comentario('meu', meu: true),
      comentario('a'),
    ]);
    await abrir(tester, servidor);
    Future<void> responder(String o) => tocar(
      tester,
      find.descendant(of: find.byType(AlertDialog), matching: find.text(o)),
    );
    await tocar(tester, find.text('Apagar'));
    await responder('Cancelar');
    expect(servidor.todos, hasLength(2));
    servidor.motivo = MotivoSemComentario.semConexao;
    await tocar(tester, find.text('Apagar'));
    await responder('Apagar');
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    servidor.motivo = null;
    await tocar(tester, find.text('Apagar'));
    await responder('Apagar');
    expect(find.text('Texto meu'), findsNothing);
    expect(find.text('Comentários (1)'), findsOneWidget);
    expect(find.text('Escrever um comentário'), findsOneWidget);
  });

  testWidgets('denunciar pergunta o motivo e agradece', (tester) async {
    final servidor = ComentariosFalsos([comentario('a'), comentario('b')]);
    await abrir(tester, servidor);
    await tocar(tester, find.text('Denunciar').first);
    servidor.motivo = MotivoSemComentario.demais;
    await tocar(tester, find.text('Spam ou propaganda'));
    expect(find.textContaining('Muitas tentativas'), findsOneWidget);
    servidor.motivo = null;
    await tocar(tester, find.text('Spam ou propaganda'));
    expect(servidor.denuncias, [('a', MotivoDaDenuncia.spam)]);
    expect(find.text('Denunciado. Obrigado.'), findsOneWidget);
    expect(find.text('Denunciar'), findsOneWidget);
  });

  testWidgets('o meu, oculto, aparece só para mim e fora da contagem', (
    tester,
  ) async {
    await abrir(
      tester,
      ComentariosFalsos([comentario('meu', meu: true, oculto: true)]),
    );
    expect(find.text('Comentários (0)'), findsOneWidget);
    expect(find.textContaining('Só você o vê'), findsOneWidget);
  });

  testWidgets('lugar adulto escondido não mostra nem consulta', (tester) async {
    final servidor = ComentariosFalsos([comentario('a')]);
    Widget secao(FiltroLugares filtro) => ProviderScope(
      key: ValueKey(filtro),
      overrides: [
        configuracaoProvider.overrideWithValue(
          (Configuracao.validar(
            demo: false,
            apiUrl: 'https://api.exemplo.com',
            tileUrl: Configuracao.tileUrlPadrao,
          ) as Ok<Configuracao>).valor,
        ),
        filtroDosComentariosProvider.overrideWithValue(filtro),
        repositorioComentariosProvider.overrideWith((ref, _) => servidor),
        comentariosGuardadosProvider.overrideWithValue(GuardadosFalsos()),
      ],
      child: MaterialApp(
        theme: temaClaro,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SecaoComentarios(clubeAdulto.ponto, ficticio: false),
          ),
        ),
      ),
    );
    await tester.pumpWidget(secao(const FiltroLugares()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Comentários'), findsNothing);
    expect(servidor.leituras, isEmpty);
    await tester.pumpWidget(secao(const FiltroLugares(adultos: true)));
    await tester.pumpAndSettle();
    expect(find.text('Comentários (1)'), findsOneWidget);
  });

  testWidgets('na demonstração leva o selo e diz que fica no aparelho', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.text('Bar do Pátio'));
    expect(
      find.descendant(
        of: find.byType(SecaoComentarios),
        matching: find.text('Demonstração'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('ficam só neste aparelho'), findsOneWidget);
    await tocar(tester, find.text('Escrever um comentário'));
    expect(find.textContaining('fica só neste aparelho'), findsOneWidget);
    expect(find.textContaining('públicos'), findsNothing);
  });

  for (final escuro in [false, true]) {
    testWidgets(
      'texto longo a 200% cabe, no tema ${escuro ? 'escuro' : 'claro'}',
      (tester) async {
        if (escuro) {
          tester.platformDispatcher.platformBrightnessTestValue =
              Brightness.dark;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
        }
        final servidor = ComentariosFalsos([
          comentario('a', apelido: 'M' * 30, texto: 'palavra ' * 62),
          comentario('b', texto: 'W' * 500),
        ]);
        await abrir(tester, servidor);
        usarTela(tester, const Size(320, 568), texto: 2);
        await tester.pumpAndSettle();
        esperarTextoInteiro(tester);
        await tocar(tester, find.text('Denunciar').first);
        esperarTextoInteiro(tester);
        await tocar(tester, find.byTooltip('Fechar').last);
        await tocar(tester, find.text('Escrever um comentário'));
        // Com o teclado aberto ainda dá para escrever e publicar
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        esperarTextoInteiro(tester);
        await tester.ensureVisible(campo(rotuloApelido));
        await tester.enterText(campo(rotuloApelido), 'Ana');
        await tester.enterText(campo('Comentário'), 'Bom');
        await tester.pumpAndSettle();
        await tocar(tester, find.byType(Checkbox));
        servidor.motivo = MotivoSemComentario.semConexao;
        await tocar(tester, find.text('Publicar'));
        esperarTextoInteiro(tester);
        expect(
          find.textContaining('Sem conexão').hitTestable(),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('leitor de tela: título, comentário inteiro e quem denunciar', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrir(tester, ComentariosFalsos([comentario('a', apelido: 'Bia')]));
    expect(
      tester.getSemantics(find.text('Comentários (1)')),
      isSemantics(label: 'Comentários (1)', isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Texto a')).label,
      'Bia\n27/12/2026\nTexto a',
    );
    expect(
      find.bySemanticsLabel('Denunciar o comentário de Bia'),
      findsOneWidget,
    );
    leitor.dispose();
  });

  testWidgets('trocar o idioma do sistema troca tudo, até o erro', (
    tester,
  ) async {
    final servidor = ComentariosFalsos([comentario('a')])
      ..motivo = MotivoSemComentario.semConexao;
    await abrir(tester, servidor);
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pumpAndSettle();
    expect(find.textContaining('No connection'), findsOneWidget);
    expect(find.text('Comments'), findsOneWidget);
    servidor.motivo = null;
    await tocar(tester, find.text('Try again'));
    expect(find.text('Comments (1)'), findsOneWidget);
    expect(find.text('Dec 27, 2026'), findsOneWidget);
  });
}
