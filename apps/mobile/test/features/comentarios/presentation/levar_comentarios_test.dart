import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/comentarios.dart';
import '../../../apoio/contrato_autenticacao.dart';
import '../../../apoio/falsos.dart';

void main() {
  late AutenticacaoFalsa provedor;
  late ComentariosFalsos comentarios;
  late GuardadosFalsos guardados;
  const pergunta = 'Levar seus comentários deste aparelho para sua conta?';

  setUp(() async {
    provedor = AutenticacaoFalsa();
    await provedor.criar(email, senha);
    provedor.abrirLinkDeVerificacao(email);
    await provedor.atualizar();
    comentarios = ComentariosFalsos()..semConta = 2;
    guardados = GuardadosFalsos();
  });

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> irParaConta(WidgetTester tester, {bool en = false}) async {
    await tocar(tester, find.byTooltip(en ? 'Settings' : 'Configurações'));
    await tester.scrollUntilVisible(find.text(en ? 'Account' : 'Conta'), 200);
    await tocar(tester, find.text(en ? 'Account' : 'Conta'));
  }

  Future<void> abrirConta(WidgetTester tester, {bool en = false}) async {
    await abrirApp(
      tester,
      demo: false,
      autenticacao: provedor,
      comentarios: comentarios,
      comentariosGuardados: guardados,
      lingua: en ? const Locale('en') : const Locale('pt', 'BR'),
      lugares: LugaresFalsos([
        const PontoInteresse(
          id: 'osm-n1',
          nome: 'Bar Real',
          categoria: Categoria.bar,
          local: ondeEstou,
        ),
      ]),
    );
    await irParaConta(tester, en: en);
  }

  testWidgets('leva, diz quantos foram, e não pergunta mais', (tester) async {
    await abrirConta(tester);
    expect(find.text(pergunta), findsOneWidget);
    expect(find.textContaining('Você escreveu 2'), findsOneWidget);
    await tocar(tester, find.text('Levar comentários deste aparelho'));
    expect(find.textContaining('Os seus 2 comentários agora'), findsOneWidget);
    expect(comentarios.semConta, isNull);
    await tocar(tester, find.byTooltip('Voltar'));
    await tocar(tester, find.text('Conta'));
    expect(find.text(pergunta), findsNothing);
    expect(find.text('Levar comentários deste aparelho'), findsNothing);
  });

  testWidgets('"agora não" não muda nada e deixa só o botão', (tester) async {
    await abrirConta(tester);
    await tocar(tester, find.text('Agora não'));
    expect(comentarios.semConta, 2);
    for (var i = 0; i < 2; i++) {
      expect(find.text(pergunta), findsNothing);
      expect(find.text('Levar comentários deste aparelho'), findsOneWidget);
      await tocar(tester, find.byTooltip('Voltar'));
      await tocar(tester, find.text('Conta'));
    }
    await tocar(tester, find.text('Levar comentários deste aparelho'));
    expect(comentarios.semConta, isNull);
  });

  testWidgets('se falhar, explica e oferece tentar de novo', (tester) async {
    await abrirConta(tester);
    comentarios.motivo = MotivoSemComentario.semConexao;
    await tocar(tester, find.text('Levar comentários deste aparelho'));
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    expect(comentarios.semConta, 2);
    comentarios.motivo = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(comentarios.semConta, isNull);
  });

  testWidgets('sem comentários, sem conta ou sem confirmar, não pergunta', (
    tester,
  ) async {
    comentarios.semConta = 0;
    await abrirConta(tester);
    expect(find.textContaining('deste aparelho'), findsNothing);
    comentarios.semConta = 2;
    await tocar(tester, find.text('Sair da conta'));
    expect(find.textContaining('deste aparelho'), findsNothing);
    await provedor.criar('nova@exemplo.com', senha);
    await tester.pumpAndSettle();
    expect(find.textContaining('deste aparelho'), findsNothing);
    provedor.abrirLinkDeVerificacao('nova@exemplo.com');
    await tocar(tester, find.text('Já abri o link'));
    expect(find.text(pergunta), findsOneWidget);
  });

  testWidgets('sair da tela no meio não interrompe', (tester) async {
    await abrirConta(tester);
    comentarios.espera = Completer();
    await tester.ensureVisible(find.text('Levar comentários deste aparelho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Levar comentários deste aparelho'));
    await tester.pump();
    expect(find.text('Levando…'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    comentarios.espera!.complete();
    await tester.pumpAndSettle();
    expect(comentarios.semConta, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dois meus no mesmo lugar: os dois aparecem e se editam', (
    tester,
  ) async {
    comentarios.todos = [
      comentario('c2', apelido: 'Ana', texto: 'Da conta', meu: true),
      comentario('c1', apelido: 'Aninha', texto: 'Do aparelho', meu: true),
      comentario('a', texto: 'De outra pessoa'),
    ];
    await abrirConta(tester);
    for (var i = 0; i < 2; i++) {
      await tocar(tester, find.byTooltip('Voltar'));
    }
    await tocar(tester, find.text('Bar Real'));
    await tester.ensureVisible(find.text('Do aparelho'));
    expect(find.text('Da conta'), findsOneWidget);
    expect(find.text('Comentários (3)'), findsOneWidget);
    expect(find.text('Escrever um comentário'), findsNothing);
    await tocar(tester, find.text('Apagar').last);
    await tocar(tester, find.text('Apagar').last);
    expect(find.text('Do aparelho'), findsNothing);
    expect(find.text('Da conta'), findsOneWidget);
    expect(find.text('Comentários (2)'), findsOneWidget);
    expect(find.text('Escrever um comentário'), findsNothing);
  });

  testWidgets('em inglês, a 200%, em tela pequena, com leitor', (tester) async {
    final semantica = tester.ensureSemantics();
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirConta(tester, en: true);
    final botao = find.text('Bring comments from this phone');
    await tester.scrollUntilVisible(
      botao,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    esperarTextoInteiro(tester);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tocar(tester, botao);
    expect(
      tester.getSemantics(find.textContaining('Your 2 comments are now')),
      isSemantics(isLiveRegion: true),
    );
    semantica.dispose();
  });
}
