import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/comentarios.dart';
import '../../../apoio/contrato_autenticacao.dart';
import '../../../apoio/falsos.dart';

/// Anda junto com o tempo do teste.
final class _RelogioDoTeste implements Relogio {
  _RelogioDoTeste(this._tester);

  final WidgetTester _tester;

  @override
  DateTime agora() => _tester.binding.clock.now();
}

void main() {
  late AutenticacaoFalsa provedor;
  setUp(() => provedor = AutenticacaoFalsa());

  Finder botao(String texto) => find.ancestor(
    of: find.textContaining(texto),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  bool ligado(WidgetTester tester, String texto) =>
      tester.widget<ButtonStyleButton>(botao(texto)).enabled;

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirConta(
    WidgetTester tester, {
    bool demo = false,
    Locale lingua = const Locale('pt', 'BR'),
  }) async {
    await abrirApp(
      tester,
      autenticacao: provedor,
      demo: demo,
      lingua: lingua,
      relogioDoTeste: _RelogioDoTeste(tester),
    );
    final en = lingua.languageCode == 'en';
    await tocar(tester, find.byTooltip(en ? 'Settings' : 'Configurações'));
    await tester.scrollUntilVisible(find.text(en ? 'Account' : 'Conta'), 200);
    await tocar(tester, find.text(en ? 'Account' : 'Conta'));
  }

  group('recuperar a senha', () {
    Future<void> abrir(WidgetTester tester, {String digitado = ''}) async {
      await abrirConta(tester);
      await tocar(tester, botao('Entrar'));
      if (digitado.isNotEmpty) {
        await tester.enterText(find.byType(TextField).first, digitado);
        await tester.pumpAndSettle();
      }
      await tocar(tester, botao('Esqueci minha senha'));
    }

    testWidgets('a mesma resposta com ou sem conta, e espera entre pedidos', (
      tester,
    ) async {
      await provedor.criar(email, senha);
      await provedor.sair();
      await abrir(tester, digitado: email);
      expect(find.text(email), findsOneWidget);
      const recado = 'Se este e-mail tiver uma conta';
      await tocar(tester, botao('Enviar link'));
      expect(find.textContaining(recado), findsOneWidget);
      expect(ligado(tester, 'Enviar de novo em 60 s'), isFalse);
      await tester.pump(const Duration(seconds: 20));
      expect(ligado(tester, 'Enviar de novo em 40 s'), isFalse);
      await tester.pump(const Duration(seconds: 40));
      await tester.enterText(find.byType(TextField), 'ninguem@exemplo.com');
      await tocar(tester, botao('Enviar link'));
      expect(find.textContaining(recado), findsOneWidget);
      expect(find.textContaining('caixa de spam'), findsOneWidget);
      await tocar(tester, find.byTooltip('Voltar'));
      expect(botao('Esqueci minha senha'), findsOneWidget);
    });

    testWidgets('confere o e-mail e mostra a falha sem detalhe técnico', (
      tester,
    ) async {
      await abrir(tester);
      await tocar(tester, botao('Enviar link'));
      expect(find.text('Confira o endereço de e-mail.'), findsOneWidget);
      provedor.motivo = MotivoSemConta.foraDoAr;
      await tester.enterText(find.byType(TextField), email);
      await tocar(tester, botao('Enviar link'));
      expect(find.textContaining('fora do ar'), findsOneWidget);
      expect(ligado(tester, 'Enviar link'), isTrue);
    });
  });

  group('confirmar o e-mail', () {
    testWidgets('reenvia com espera, e o aviso some depois de confirmar', (
      tester,
    ) async {
      await provedor.criar(email, senha);
      await abrirConta(tester);
      await tocar(tester, botao('Enviar o link de novo'));
      expect(find.textContaining('Enviado.'), findsOneWidget);
      expect(ligado(tester, 'Enviar de novo em'), isFalse);
      await tocar(tester, botao('Já abri o link'));
      expect(find.textContaining('Ainda não consta'), findsOneWidget);
      provedor.abrirLinkDeVerificacao(email);
      await tocar(tester, botao('Já abri o link'));
      expect(find.textContaining('ainda não foi confirmado'), findsNothing);
      expect(find.text('E-mail confirmado'), findsOneWidget);
      expect(find.text(email), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
    });

    testWidgets('puxar a tela também confere', (tester) async {
      await provedor.criar(email, senha);
      await abrirConta(tester);
      provedor.abrirLinkDeVerificacao(email);
      await tester.fling(find.text(email), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('E-mail confirmado'), findsOneWidget);
    });

    testWidgets('sair do app e voltar também confere', (tester) async {
      await provedor.criar(email, senha);
      await abrirConta(tester);
      provedor.abrirLinkDeVerificacao(email);
      for (final estado in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(estado);
        await tester.pumpAndSettle();
      }
      expect(find.text('E-mail confirmado'), findsOneWidget);
    });

    testWidgets('em inglês, a 200%, em tela pequena, e com leitor', (
      tester,
    ) async {
      final semantica = tester.ensureSemantics();
      usarTela(tester, const Size(320, 568), texto: 2);
      await provedor.criar(email, senha);
      await abrirConta(tester, lingua: const Locale('en'));
      esperarTextoInteiro(tester);
      await tocar(tester, botao('Send the link again'));
      esperarTextoInteiro(tester);
      expect(
        tester.getSemantics(find.textContaining('Sent. Check')),
        isSemantics(isLiveRegion: true),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantica.dispose();
      await tester.pump(const Duration(minutes: 1));
    });
  });

  testWidgets('sem confirmar, explica ao publicar e nada se perde', (
    tester,
  ) async {
    await provedor.criar(email, senha);
    final comentarios = ComentariosFalsos();
    await abrirApp(
      tester,
      demo: false,
      autenticacao: provedor,
      relogioDoTeste: _RelogioDoTeste(tester),
      comentarios: comentarios,
      comentariosGuardados: GuardadosFalsos(nome: 'Ana'),
      lugares: LugaresFalsos([
        const PontoInteresse(
          id: 'osm-n1',
          nome: 'Bar Real',
          categoria: Categoria.bar,
          local: ondeEstou,
        ),
      ]),
    );
    await tocar(tester, find.text('Bar Real'));
    await tocar(tester, botao('Escrever um comentário'));
    await tester.enterText(find.byType(TextField).last, 'Ótimo lugar.');
    await tester.pumpAndSettle();
    await tocar(tester, botao('Publicar'));
    expect(find.textContaining('Confirme o seu e-mail'), findsOneWidget);
    expect(find.text('Ótimo lugar.'), findsOneWidget);
    expect(comentarios.chaves, isEmpty);
    await tocar(tester, botao('Enviar o link de novo'));
    expect(provedor.pedidos, contains('reenviarVerificacao'));
    // Confirmou por fora: o próximo toque já publica
    provedor.abrirLinkDeVerificacao(email);
    await tocar(tester, botao('Publicar'));
    expect(comentarios.chaves, hasLength(1));
    expect(find.text('Ótimo lugar.'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
  });
}
