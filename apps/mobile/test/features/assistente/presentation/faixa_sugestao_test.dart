import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/assistente/presentation/botao_assistente.dart';
import 'package:kairos/features/assistente/presentation/faixa_sugestao.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/assistente.dart';

const _teatro = PontoInteresse(
  id: 'teatro',
  nome: 'Teatro Novo',
  categoria: Categoria.turismo,
  temas: ['teatro'],
  local: ondeEstou,
);
const _cinema = PontoInteresse(
  id: 'cinema',
  nome: 'Cine Rex',
  categoria: Categoria.cinema,
  local: ondeEstou,
);
const _bar = PontoInteresse(
  id: 'bar',
  nome: 'Boteco',
  categoria: Categoria.bar,
  local: ondeEstou,
);
const _adulto = PontoInteresse(
  id: 'adulto',
  nome: 'Cine Privê',
  categoria: Categoria.cinema,
  local: ondeEstou,
  adulto: true,
);

void main() {
  final faixa = find.byType(FaixaSugestao);
  Finder naFaixa(String texto) =>
      find.descendant(of: faixa, matching: find.textContaining(texto));

  Future<void> irEVoltar(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('fica acima da busca, ao lado do botão, e abre o lugar', (
    tester,
  ) async {
    final memoria = MemoriaFalsa(const Memoria(gostos: ['gosta de cinema']));
    await abrirApp(tester, memoria: memoria);
    expect(naFaixa('Para você: Cine Aurora'), findsOneWidget);
    expect(naFaixa('Gosta de cinema'), findsOneWidget);
    final onde = tester.getRect(faixa);
    final botao = tester.getRect(find.byType(BotaoAssistente));
    expect(onde.right, lessThan(botao.left));
    expect(onde.bottom, closeTo(botao.bottom, 1));
    expect(
      onde.bottom,
      lessThan(tester.getRect(find.byType(PainelPesquisa)).top),
    );
    await tester.tap(faixa);
    await tester.pumpAndSettle();
    expect(find.byType(PainelLugar), findsOneWidget);
    expect(memoria.guardada.escolhas, {Tema.cinema: 1});
    expect(memoria.guardada.sugeridos, ['demo-cine-aurora']);
  });

  testWidgets('sem gostos, convida; ao contar um, sugere na hora', (
    tester,
  ) async {
    final memoria = MemoriaFalsa();
    await abrirApp(tester, memoria: memoria);
    expect(naFaixa('Do que você gosta?'), findsOneWidget);
    await tester.tap(faixa);
    await tester.pumpAndSettle();
    expect(find.byType(TelaAssistente), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'adoro cinema');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.textContaining('Vou lembrar: gosta de cinema'), findsOneWidget);
    expect(memoria.guardada.gostos, ['gosta de cinema']);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(naFaixa('Cine Aurora'), findsOneWidget);
  });

  testWidgets('ao reabrir o app, sugere outro lugar do perfil', (tester) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos(const [_bar, _teatro, _cinema]),
      memoria: MemoriaFalsa(
        const Memoria(gostos: ['gosta de cinema', 'gosta de teatro']),
      ),
    );
    final antes = naFaixa('Teatro Novo').evaluate().isNotEmpty;
    await irEVoltar(tester);
    expect(naFaixa(antes ? 'Cine Rex' : 'Teatro Novo'), findsOneWidget);
    await irEVoltar(tester);
    expect(naFaixa(antes ? 'Teatro Novo' : 'Cine Rex'), findsOneWidget);
  });

  testWidgets('o botão dá outra do perfil; sem outra, ele não aparece', (
    tester,
  ) async {
    final outra = find.byTooltip('Outra sugestão');
    final lugares = LugaresFalsos(const [_bar, _teatro, _cinema]);
    await abrirApp(
      tester,
      demo: false,
      lugares: lugares,
      memoria: MemoriaFalsa(
        const Memoria(gostos: ['gosta de cinema', 'gosta de teatro']),
      ),
    );
    final antes = naFaixa('Teatro Novo').evaluate().isNotEmpty;
    for (final teatro in [!antes, antes, !antes]) {
      await tester.tap(outra);
      await tester.pumpAndSettle();
      expect(naFaixa(teatro ? 'Teatro Novo' : 'Cine Rex'), findsOneWidget);
    }
    // Pedir outra não abre o lugar
    expect(find.byType(PainelLugar), findsNothing);
    lugares.emitir(
      LugaresMudaram(
        alterados: const [],
        removidos: const {'cinema'},
        atualizadoEm: noiteDeDomingo,
      ),
    );
    await tester.pumpAndSettle();
    expect(naFaixa('Teatro Novo'), findsOneWidget);
    expect(outra, findsNothing);
  });

  for (final (nome, temas, memoria, abre, motivo) in [
    (
      'Teatro Municipal de São Paulo',
      ['teatro'],
      const Memoria(gostos: ['likes theater']),
      22,
      'You like theater · opens 22:00',
    ),
    (
      'Edifício Altino Arantes',
      ['atracao'],
      const Memoria(escolhas: {Tema.atracao: 6}),
      8,
      'Your usual: sightseeing · open now',
    ),
  ]) {
    testWidgets('em inglês, "$motivo" cabe em duas linhas', (tester) async {
      final lugar = PontoInteresse(
        id: 'lugar',
        nome: nome,
        categoria: Categoria.turismo,
        local: ondeEstou,
        temas: temas,
        horario: Horario(
          fusoMinutos: -180,
          periodos: [Periodo(dia: 7, abre: abre * 60, fecha: 23 * 60)],
        ),
      );
      await abrirApp(
        tester,
        demo: false,
        lingua: const Locale('en'),
        lugares: LugaresFalsos([lugar, _bar, _cinema]),
        memoria: MemoriaFalsa(memoria),
      );
      expect(naFaixa(nome), findsOneWidget);
      expect(naFaixa(motivo), findsOneWidget);
      expect(tester.getSize(faixa).height, Tamanhos.botaoFlutuante);
    });
  }

  testWidgets('em outra cidade, sugere algo de lá', (tester) async {
    await abrirApp(
      tester,
      memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de bar'])),
    );
    expect(naFaixa('Bar do Pátio'), findsOneWidget);
    await tester.tap(find.byTooltip('Explorar outro lugar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'rio de jan');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rio de Janeiro').last);
    await tester.pumpAndSettle();
    expect(naFaixa('Bar da Enseada'), findsOneWidget);
  });

  testWidgets('atualizar os lugares não troca a sugestão que ainda serve', (
    tester,
  ) async {
    final lugares = LugaresFalsos(const [_cinema]);
    await abrirApp(
      tester,
      demo: false,
      lugares: lugares,
      memoria: MemoriaFalsa(
        const Memoria(gostos: ['gosta de cinema', 'gosta de teatro']),
      ),
    );
    expect(naFaixa('Cine Rex'), findsOneWidget);
    LugaresMudaram mudanca(List<PontoInteresse> novos, Set<String> sairam) =>
        LugaresMudaram(
          alterados: novos,
          removidos: sairam,
          atualizadoEm: noiteDeDomingo,
        );
    lugares.emitir(mudanca(const [_teatro], const {}));
    await tester.pumpAndSettle();
    expect(naFaixa('Cine Rex'), findsOneWidget);
    lugares.emitir(mudanca(const [], const {'cinema'}));
    await tester.pumpAndSettle();
    expect(naFaixa('Teatro Novo'), findsOneWidget);
  });

  testWidgets('nada do perfil por perto: diz isso, sem empurrar outra coisa', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos(const [_bar]),
      memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de teatro'])),
    );
    expect(naFaixa('Nada do seu gosto agora'), findsOneWidget);
    expect(naFaixa('Boteco'), findsNothing);
  });

  testWidgets('o recado de sem conexão toma o lugar da barra', (tester) async {
    final lugares = LugaresFalsos(const [_cinema]);
    await abrirApp(
      tester,
      demo: false,
      lugares: lugares,
      memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de cinema'])),
    );
    expect(faixa, findsOneWidget);
    lugares
      ..resposta = const Erro(FalhaLugares('Sem conexão.'))
      ..derrubar(const FalhaLugares('Sem conexão.'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Sem conexão.'), findsOneWidget);
    expect(faixa, findsNothing);
  });

  testWidgets('apagar a memória tira a sugestão que vinha do costume', (
    tester,
  ) async {
    await abrirApp(
      tester,
      memoria: MemoriaFalsa(const Memoria(escolhas: {Tema.cinema: 6})),
    );
    expect(naFaixa('Costuma escolher cinema'), findsOneWidget);
    await ProviderScope.containerOf(tester.element(faixa))
        .read(memoriaProvider.notifier)
        .esquecerTudo();
    await tester.pumpAndSettle();
    expect(naFaixa('Do que você gosta?'), findsOneWidget);
  });

  testWidgets('com o tempo, o motivo muda e o que fechou sai', (tester) async {
    final relogio = RelogioParado(noiteDeDomingo);
    await abrirApp(
      tester,
      relogioDoTeste: relogio,
      memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de cinema'])),
    );
    expect(naFaixa('hoje às 21:00'), findsOneWidget);
    // 21h30: a sessão começou
    relogio.hora = noiteDeDomingo.add(const Duration(hours: 1));
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(naFaixa('acontece agora'), findsOneWidget);
    // 23h40: o cinema fechou
    relogio.hora = noiteDeDomingo.add(const Duration(hours: 3, minutes: 10));
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(naFaixa('Nada do seu gosto agora'), findsOneWidget);
  });

  testWidgets('toque duplo no convite abre uma conversa só', (tester) async {
    await abrirApp(tester);
    await tester.tap(faixa);
    await tester.tap(faixa);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaAssistente), findsNothing);
  });

  testWidgets('aprende com o que a pessoa abre e aonde vai', (tester) async {
    final memoria = MemoriaFalsa();
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos(const [_bar, _adulto]),
      memoria: memoria,
    );
    await tester.enterText(find.byType(TextField), 'boteco');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('Boteco').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Como chegar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Como chegar'));
    await tester.pumpAndSettle();
    expect(memoria.guardada.escolhas, {Tema.bar: 4});
  });

  testWidgets('a memória mostra os costumes e deixa apagar um', (tester) async {
    final memoria = MemoriaFalsa(
      const Memoria(escolhas: {Tema.teatro: 5, Tema.bar: 1}),
    );
    await abrirApp(tester, memoria: memoria);
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Memória do assistente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Memória do assistente'));
    await tester.pumpAndSettle();
    expect(find.text('bares'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Apagar: teatro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Apagar: teatro'));
    await tester.pumpAndSettle();
    expect(memoria.guardada.escolhas, {Tema.bar: 1});
  });

  testWidgets('cabe inteira com texto grande; em tela baixa, sai', (
    tester,
  ) async {
    usarTela(tester, const Size(390, 844), texto: 1.3);
    await abrirApp(
      tester,
      memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de cinema'])),
    );
    expect(faixa, findsOneWidget);
    esperarTextoInteiro(tester);
    usarTela(tester, const Size(844, 390));
    await tester.pumpAndSettle();
    expect(faixa, findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('lugar adulto não entra na memória', () async {
    final memoria = MemoriaFalsa();
    final container = ProviderContainer(
      overrides: [repositorioMemoriaProvider.overrideWithValue(memoria)],
    );
    addTearDown(container.dispose);
    final guardada = container.read(memoriaProvider.notifier);
    await guardada.escolheuLugar(_adulto, 3);
    expect(memoria.guardada.escolhas, isEmpty);
    await guardada.escolheuLugar(_cinema, 3);
    expect(memoria.guardada.escolhas, {Tema.cinema: 3});
  });
}
