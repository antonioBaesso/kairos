import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/tela_sem_captura.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/conta/domain/conta.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/comentarios.dart';
import '../../../apoio/contrato_autenticacao.dart';
import '../../../apoio/falsos.dart';

void main() {
  late AutenticacaoFalsa provedor;
  setUp(() async {
    provedor = AutenticacaoFalsa();
    await provedor.criar(email, senha);
    provedor.abrirLinkDeVerificacao(email);
    await provedor.atualizar();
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

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

  testWidgets('reaberto sem conexão, continua na conta; sair volta ao começo', (
    tester,
  ) async {
    provedor.motivo = MotivoSemConta.semConexao;
    await abrirApp(tester, autenticacao: provedor, demo: false);
    await irParaConta(tester);
    expect(find.text(email), findsOneWidget);
    expect(find.text('E-mail confirmado'), findsOneWidget);
    expect(find.textContaining('favoritos, viagens'), findsOneWidget);
    provedor.motivo = null;
    await tocar(tester, find.text('Sair da conta'));
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
    expect(find.text(email), findsNothing);
    expect(find.textContaining('Sua sessão terminou'), findsNothing);
  });

  testWidgets('se não der para sair, diz e deixa tentar de novo', (
    tester,
  ) async {
    await abrirApp(tester, autenticacao: provedor, demo: false);
    await irParaConta(tester);
    provedor.motivo = MotivoSemConta.foraDoAr;
    await tocar(tester, find.text('Sair da conta'));
    expect(find.textContaining('fora do ar'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    provedor.motivo = null;
    await tocar(tester, find.text('Sair da conta'));
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
  });

  testWidgets('sessão vencida avisa na tela Conta', (tester) async {
    await abrirApp(tester, autenticacao: provedor, demo: false);
    await irParaConta(tester);
    await container(tester).read(minhaContaProvider.notifier).expirou();
    await tester.pumpAndSettle();
    expect(find.text('Sua sessão terminou. Entre de novo.'), findsOneWidget);
  });

  testWidgets('trocar de conta esquece o que era da anterior', (tester) async {
    final comentarios = ComentariosFalsos([
      comentario('meu', texto: 'Escrito pela conta', meu: true),
    ]);
    final guardados = GuardadosFalsos(nome: 'Ana');
    await abrirApp(
      tester,
      demo: false,
      autenticacao: provedor,
      comentarios: comentarios,
      comentariosGuardados: guardados,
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
    await tester.ensureVisible(find.text('Escrito pela conta'));
    expect(guardados.paginas, isNotEmpty);
    final c = container(tester);
    const outro = (id: 'osm-n2', ficticio: false);
    c.read(rascunhosProvider)[outro] = 'pela metade';

    // Vencida, a pessoa não perde o que escrevia
    await c.read(minhaContaProvider.notifier).expirou();
    comentarios.motivo = null;
    expect(c.read(rascunhosProvider), isNotEmpty);
    await tester.pumpAndSettle();
    expect(guardados.nome, isNull);

    await provedor.entrar(email, senha);
    await tester.pumpAndSettle();
    guardados.nome = 'Ana';
    comentarios.todos = [comentario('a', texto: 'De outra pessoa')];
    await c.read(minhaContaProvider.notifier).sair();
    await tester.pumpAndSettle();
    expect(find.text('Escrito pela conta'), findsNothing);
    expect(find.text('De outra pessoa'), findsOneWidget);
    expect(guardados.nome, isNull);
    expect(c.read(rascunhosProvider), isEmpty);
  });

  testWidgets('o texto de quem teve a sessão vencida não fica para outra', (
    tester,
  ) async {
    await abrirApp(tester, autenticacao: provedor, demo: false);
    final c = container(tester);
    const lugar = (id: 'osm-n2', ficticio: false);
    c.read(rascunhosProvider)[lugar] = 'pela metade';
    await c.read(minhaContaProvider.notifier).expirou();
    await provedor.entrar(email, senha);
    await tester.pumpAndSettle();
    expect(c.read(rascunhosProvider), {lugar: 'pela metade'});
    await c.read(minhaContaProvider.notifier).expirou();
    await provedor.criar('bia@exemplo.com', senha);
    await tester.pumpAndSettle();
    expect(c.read(rascunhosProvider), isEmpty);
  });

  testWidgets('abrir o app não esquece nada', (tester) async {
    final guardados = GuardadosFalsos(nome: 'Ana');
    await abrirApp(
      tester,
      demo: false,
      autenticacao: provedor,
      comentariosGuardados: guardados,
    );
    expect(guardados.nome, 'Ana');
  });

  testWidgets('a tela da senha não pode ser fotografada', (tester) async {
    final avisos = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      TelaSemCaptura.canal,
      (chamada) async {
        avisos.add(chamada.arguments);
        return null;
      },
    );
    await provedor.sair();
    await abrirApp(tester, autenticacao: provedor, demo: false);
    await irParaConta(tester);
    expect(avisos, isEmpty);
    await tocar(tester, find.widgetWithText(OutlinedButton, 'Entrar'));
    expect(avisos, [true]);
    await tocar(tester, find.text('Ainda não tenho conta'));
    expect(avisos.last, isTrue);
    await tocar(tester, find.byTooltip('Voltar'));
    expect(avisos.last, isFalse);
  });

  testWidgets('em inglês, a 200%, no escuro, com leitor de tela', (
    tester,
  ) async {
    final semantica = tester.ensureSemantics();
    usarTela(tester, const Size(320, 568), texto: 2);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await abrirApp(
      tester,
      autenticacao: provedor,
      demo: false,
      lingua: const Locale('en'),
    );
    await irParaConta(tester, en: true);
    esperarTextoInteiro(tester);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await container(tester).read(minhaContaProvider.notifier).expirou();
    await tester.pumpAndSettle();
    esperarTextoInteiro(tester);
    expect(
      tester.getSemantics(
        find.text('Your session has expired. Sign in again.'),
      ),
      isSemantics(isLiveRegion: true),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantica.dispose();
  });
}
