import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:kairos/features/conta/presentation/campos_da_conta.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/contrato_autenticacao.dart';

void main() {
  late AutenticacaoFalsa provedor;
  setUp(() => provedor = AutenticacaoFalsa());

  Finder campo(String rotulo) => find.descendant(
    of: find.ancestor(
      of: find.text(rotulo),
      matching: find.byWidgetPredicate(
        (w) => w is CampoEmail || w is CampoSenha,
      ),
    ),
    matching: find.byType(TextField),
  );
  Finder botao(String texto) => find.widgetWithText(FilledButton, texto);

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirConta(
    WidgetTester tester, {
    Locale lingua = const Locale('pt', 'BR'),
  }) async {
    await abrirApp(tester, autenticacao: provedor, demo: false, lingua: lingua);
    final en = lingua.languageCode == 'en';
    await tocar(tester, find.byTooltip(en ? 'Settings' : 'Configurações'));
    await tester.scrollUntilVisible(find.text(en ? 'Account' : 'Conta'), 200);
    await tocar(tester, find.text(en ? 'Account' : 'Conta'));
  }

  Future<void> preencher(
    WidgetTester tester, {
    String quem = email,
    String qual = senha,
    String? outra,
  }) async {
    await tester.enterText(campo('E-mail'), quem);
    await tester.enterText(campo('Senha'), qual);
    if (campo('Repita a senha').evaluate().isNotEmpty) {
      await tester.enterText(campo('Repita a senha'), outra ?? qual);
    }
  }

  testWidgets('cria a conta, volta e avisa do e-mail por confirmar', (
    tester,
  ) async {
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await preencher(tester, quem: ' Ana@Exemplo.com ');
    await tocar(tester, botao('Criar conta'));
    expect(find.text('Você entrou como'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    expect(find.textContaining('ainda não foi confirmado'), findsOneWidget);
    expect(provedor.pedidos, ['criar']);
  });

  testWidgets('dá para criar a conta só pelo teclado', (tester) async {
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await tester.showKeyboard(campo('E-mail'));
    for (final (texto, tecla) in [
      (email, TextInputAction.next),
      (senha, TextInputAction.next),
      (senha, TextInputAction.done),
    ]) {
      tester.testTextInput.enterText(texto);
      await tester.testTextInput.receiveAction(tecla);
      await tester.pumpAndSettle();
    }
    expect(find.text('Você entrou como'), findsOneWidget);
  });

  for (final (lingua, motivo, recado) in [
    ('pt', MotivoSemConta.muitasTentativas, 'Muitas tentativas'),
    ('en', MotivoSemConta.muitasTentativas, 'Too many tries'),
    ('en', MotivoSemConta.emailEmUso, 'already has an account'),
    ('en', MotivoSemConta.senhaFraca, 'too easy to guess'),
  ]) {
    testWidgets('${motivo.name} em $lingua: avisa e guarda o que foi escrito', (
      tester,
    ) async {
      final en = lingua == 'en';
      await abrirConta(tester, lingua: Locale(lingua));
      await tocar(tester, botao(en ? 'Create account' : 'Criar conta'));
      provedor.motivo = motivo;
      await tester.enterText(campo(en ? 'Email' : 'E-mail'), email);
      await tester.enterText(campo(en ? 'Password' : 'Senha'), senha);
      await tester.enterText(
        campo(en ? 'Repeat the password' : 'Repita a senha'),
        senha,
      );
      await tocar(tester, botao(en ? 'Create account' : 'Criar conta'));
      expect(find.textContaining(recado), findsOneWidget);
      expect(find.text(email), findsOneWidget);
      // O resto do app segue, sem conta
      await tocar(tester, find.byTooltip(en ? 'Back' : 'Voltar'));
      expect(
        find.text(en ? "You're not signed in" : 'Você não entrou numa conta'),
        findsOneWidget,
      );
    });
  }

  testWidgets('confere os campos antes de enviar', (tester) async {
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    expect(find.text('Confira o endereço de e-mail.'), findsNothing);
    await preencher(tester, quem: 'ana', qual: '123', outra: '1234');
    await tocar(tester, botao('Criar conta'));
    expect(find.text('Confira o endereço de e-mail.'), findsOneWidget);
    expect(find.text('Use ao menos 8 caracteres.'), findsOneWidget);
    expect(find.text('As senhas não são iguais.'), findsOneWidget);
    await preencher(tester);
    await tester.pump();
    expect(find.text('As senhas não são iguais.'), findsNothing);
    expect(provedor.pedidos, isEmpty);
  });

  testWidgets('e-mail em uso e senha fraca têm recados próprios', (
    tester,
  ) async {
    await provedor.criar(email, senha);
    await provedor.sair();
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await preencher(tester);
    await tocar(tester, botao('Criar conta'));
    expect(find.textContaining('já tem uma conta'), findsOneWidget);
    provedor.motivo = MotivoSemConta.senhaFraca;
    await tocar(tester, botao('Criar conta'));
    expect(find.textContaining('fácil de adivinhar'), findsOneWidget);
  });

  testWidgets('erro de senha é o mesmo de quem não tem conta', (tester) async {
    await provedor.criar(email, senha);
    await provedor.sair();
    await abrirConta(tester);
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Entrar'));
    for (final (quem, qual) in [(email, 'errada-123'), ('x@y.com', senha)]) {
      await preencher(tester, quem: quem, qual: qual);
      await tocar(tester, botao('Entrar'));
      expect(find.text('O e-mail ou a senha não conferem.'), findsOneWidget);
    }
    await preencher(tester);
    await tocar(tester, botao('Entrar'));
    expect(find.text('Você entrou como'), findsOneWidget);
  });

  testWidgets('sem conexão, os campos ficam, e dá para tentar de novo', (
    tester,
  ) async {
    await provedor.criar(email, senha);
    await provedor.sair();
    provedor.motivo = MotivoSemConta.semConexao;
    await abrirConta(tester);
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Entrar'));
    await preencher(tester);
    await tocar(tester, botao('Entrar'));
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    provedor.motivo = null;
    await tocar(tester, botao('Entrar'));
    expect(find.text('Você entrou como'), findsOneWidget);
  });

  testWidgets('toque duplo envia uma vez, com o botão ocupado', (tester) async {
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await preencher(tester);
    provedor.espera = Completer();
    await tester.ensureVisible(botao('Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(botao('Criar conta'));
    await tester.tap(botao('Criar conta'));
    await tester.pump();
    expect(tester.widget<FilledButton>(botao('Enviando…')).onPressed, isNull);
    provedor.espera!.complete();
    await tester.pumpAndSettle();
    expect(provedor.pedidos, ['criar']);
  });

  testWidgets('voltar no meio do envio não mexe na tela seguinte', (
    tester,
  ) async {
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await preencher(tester);
    provedor.espera = Completer();
    await tester.ensureVisible(botao('Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(botao('Criar conta'));
    await tester.pump();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    provedor.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Configurações'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a senha começa escondida e não vai para o registro', (
    tester,
  ) async {
    final linhas = <String?>[];
    final antes = debugPrint;
    debugPrint = (texto, {wrapWidth}) => linhas.add(texto);
    await abrirConta(tester);
    await tocar(tester, botao('Criar conta'));
    await preencher(tester);
    bool escondida() => tester.widget<TextField>(campo('Senha')).obscureText;
    expect(escondida(), isTrue);
    await tocar(tester, find.byTooltip('Mostrar a senha').first);
    expect(escondida(), isFalse);
    expect(
      tester.widget<TextField>(campo('Repita a senha')).obscureText,
      isTrue,
    );
    await tocar(tester, find.byTooltip('Esconder a senha'));
    expect(escondida(), isTrue);
    await tocar(tester, botao('Criar conta'));
    debugPrint = antes;
    expect(
      linhas.where((l) => l!.contains(senha) || l.contains(email)),
      isEmpty,
    );
  });

  testWidgets('o gerenciador de senhas sabe o que é cada campo', (
    tester,
  ) async {
    await abrirConta(tester);
    Iterable<String>? pistas(String rotulo) =>
        tester.widget<TextField>(campo(rotulo)).autofillHints;
    await tocar(tester, botao('Criar conta'));
    expect(pistas('E-mail'), contains(AutofillHints.username));
    expect(pistas('Senha'), [AutofillHints.newPassword]);
    await tocar(tester, find.text('Já tenho uma conta'));
    expect(pistas('Senha'), [AutofillHints.password]);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
  });

  testWidgets('o leitor de tela diz os campos, o botão da senha e o erro', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    await abrirConta(tester);
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Entrar'));
    for (final rotulo in ['E-mail', 'Senha']) {
      expect(find.bySemanticsLabel(rotulo), findsOneWidget);
    }
    expect(find.byTooltip('Mostrar a senha'), findsOneWidget);
    await preencher(tester);
    await tocar(tester, botao('Entrar'));
    expect(
      tester.getSemantics(find.text('O e-mail ou a senha não conferem.')),
      isSemantics(isLiveRegion: true),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantica.dispose();
  });

  testWidgets('em inglês, a 200%, em tela pequena e com teclado', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirConta(tester, lingua: const Locale('en'));
    esperarTextoInteiro(tester);
    await tocar(tester, botao('Create account'));
    esperarTextoInteiro(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    await tester.enterText(campo('Email'), 'ana');
    await tester.pumpAndSettle();
    await tocar(tester, botao('Create account'));
    expect(find.text('Check the email address.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.enterText(campo('Email'), email);
    await tester.enterText(campo('Password'), senha);
    await tester.enterText(campo('Repeat the password'), senha);
    await tester.pumpAndSettle();
    await tocar(tester, botao('Create account'));
    expect(find.text("You're signed in as"), findsOneWidget);
  });

  testWidgets('a demonstração avisa que a conta é de mentira', (tester) async {
    await abrirApp(tester, autenticacao: provedor);
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Conta'));
    expect(find.text('Demonstração'), findsOneWidget);
    await tocar(tester, botao('Criar conta'));
    expect(find.textContaining('Não use uma senha de verdade'), findsOneWidget);
  });
}
