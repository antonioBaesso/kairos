import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/comentarios.dart';
import '../../../apoio/contrato_autenticacao.dart';

void main() {
  late AutenticacaoFalsa provedor;
  late ComentariosFalsos comentarios;
  setUp(() async {
    provedor = AutenticacaoFalsa();
    await provedor.criar(email, senha);
    provedor.pedidos.clear();
    comentarios = ComentariosFalsos([comentario('meu', meu: true)]);
  });

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester tester, {bool en = false}) async {
    await abrirApp(
      tester,
      demo: false,
      autenticacao: provedor,
      comentarios: comentarios,
      lingua: en ? const Locale('en') : const Locale('pt', 'BR'),
    );
    await tocar(tester, find.byTooltip(en ? 'Settings' : 'Configurações'));
    await tester.scrollUntilVisible(find.text(en ? 'Account' : 'Conta'), 200);
    await tocar(tester, find.text(en ? 'Account' : 'Conta'));
    final excluirConta = find.text(en ? 'Delete account' : 'Excluir conta');
    await tester.scrollUntilVisible(
      excluirConta,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tocar(tester, excluirConta);
  }

  Future<void> excluir(
    WidgetTester tester, {
    String qual = senha,
    String resposta = 'Excluir de vez',
  }) async {
    await tester.enterText(find.byType(TextField), qual);
    await tocar(tester, find.text('Excluir a minha conta'));
    expect(find.textContaining('Não dá para desfazer'), findsWidgets);
    await tocar(tester, find.text(resposta));
  }

  testWidgets('apaga no servidor, depois o login, e sai', (tester) async {
    await abrir(tester);
    expect(find.textContaining('continuam neste celular'), findsOneWidget);
    await excluir(tester);
    expect(find.text('Conta excluída'), findsOneWidget);
    expect(comentarios.todos, isEmpty);
    expect(provedor.pedidos, ['confirmarSenha', 'excluir']);
    await tocar(tester, find.text('Pronto'));
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
    expect(await provedor.entrar(email, senha), isA<Erro<Conta>>());
    expect(find.text('Sua sessão terminou. Entre de novo.'), findsNothing);
  });

  testWidgets('cancelar, faltar a senha ou errá-la não muda nada', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, find.text('Excluir a minha conta'));
    expect(find.text('Digite a sua senha.'), findsOneWidget);
    await excluir(tester, resposta: 'Cancelar');
    expect(provedor.pedidos, isEmpty);
    await excluir(tester, qual: 'errada-123');
    expect(find.text('Senha errada.'), findsOneWidget);
    expect(provedor.pedidos, ['confirmarSenha']);
    expect(comentarios.todos, hasLength(1));
    await tocar(tester, find.byTooltip('Voltar'));
    expect(find.text(email), findsOneWidget);
  });

  testWidgets('servidor fora do ar: a conta fica, e dá para repetir', (
    tester,
  ) async {
    await abrir(tester);
    comentarios.motivo = MotivoSemComentario.semConexao;
    await excluir(tester);
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    expect(find.textContaining('já foram apagados'), findsNothing);
    expect(provedor.pedidos, ['confirmarSenha']);
    comentarios.motivo = null;
    await excluir(tester);
    expect(find.text('Conta excluída'), findsOneWidget);
  });

  testWidgets('falha só no login: diz o que já foi e termina na repetição', (
    tester,
  ) async {
    await abrir(tester);
    comentarios.espera = Completer();
    await tester.enterText(find.byType(TextField), senha);
    await tocar(tester, find.text('Excluir a minha conta'));
    await tester.tap(find.text('Excluir de vez'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Excluindo…'), findsOneWidget);
    provedor.motivo = MotivoSemConta.semConexao;
    comentarios.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('já foram apagados'), findsOneWidget);
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    provedor.motivo = null;
    await excluir(tester);
    expect(find.text('Conta excluída'), findsOneWidget);
  });

  testWidgets('sair da tela no meio não deixa pela metade', (tester) async {
    await abrir(tester);
    comentarios.espera = Completer();
    await tester.enterText(find.byType(TextField), senha);
    await tocar(tester, find.text('Excluir a minha conta'));
    await tester.tap(find.text('Excluir de vez'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    comentarios.espera!.complete();
    await tester.pumpAndSettle();
    expect(provedor.pedidos.last, 'excluir');
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('em inglês, a 200%, em tela pequena, com leitor', (tester) async {
    final semantica = tester.ensureSemantics();
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrir(tester, en: true);
    esperarTextoInteiro(tester);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.enterText(find.byType(TextField), senha);
    await tocar(tester, find.text('Delete my account'));
    esperarTextoInteiro(tester);
    await tocar(tester, find.text('Delete for good'));
    expect(
      tester.getSemantics(
        find.textContaining('The comments in it are gone too'),
      ),
      isSemantics(isLiveRegion: true),
    );
    esperarTextoInteiro(tester);
    semantica.dispose();
  });
}
