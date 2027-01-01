import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/atalho.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/configuracoes/application/preferencias.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/preferencias.dart';
import '../../../apoio/roteiros.dart';
import '../../../apoio/viagens.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final bar2 = lugarAberto('bar2', Categoria.bar, passo: 3);
  final vista = lugarAberto('vista', Categoria.turismo, passo: 6);
  final comida = lugarAberto('comida', Categoria.restaurante, passo: 12);
  final pedir = find.widgetWithText(Atalho, 'Me surpreenda');
  Finder item(String id) => find.widgetWithText(ItemLugar, 'Lugar $id');

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> conversar(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Perguntar ao assistente'));
    await tester.pumpAndSettle();
  }

  testWidgets('o botão monta a surpresa sem favorito nem lugar de viagem', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar, bar2, vista, comida]),
      favoritos: FavoritosFalsos([Favorito(bar, ficticio: false)]),
      viagens: ViagensFalsas([
        criarViagem('v', lugares: [(ponto: vista, ficticio: false)]),
      ]),
    );
    await conversar(tester);
    await tocar(tester, pedir);
    expect(item('bar2'), findsOneWidget);
    expect(item('comida'), findsOneWidget);
    expect(item('bar'), findsNothing);
    expect(item('vista'), findsNothing);
    expect(find.textContaining('a até 3 km'), findsOneWidget);
    expect(find.byType(SeloDemonstracao), findsNothing);
  });

  testWidgets('o botão fica à vista no começo, na conversa e digitando', (
    tester,
  ) async {
    await abrirApp(tester);
    await conversar(tester);
    final tela = Offset.zero & const Size(390, 844);
    void aVista() {
      expect(pedir.hitTestable(), findsOneWidget);
      expect(tela.contains(tester.getCenter(pedir)), isTrue);
    }

    aVista();
    await tocar(tester, pedir);
    await tocar(tester, pedir);
    aVista();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    aVista();

    // Deitado e com o teclado, ele vira ícone ao lado do campo
    usarTela(tester, const Size(844, 390));
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(pedir, findsNothing);
    expect(find.byTooltip('Me surpreenda').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('escrever "sem restaurante" tira os restaurantes', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([comida, bar, vista]),
    );
    await conversar(tester);
    await tester.enterText(
      find.byType(TextField),
      'me surpreenda mas sem restaurante',
    );
    await tester.pump();
    await tocar(tester, find.byTooltip('Enviar'));
    expect(item('bar'), findsOneWidget);
    expect(item('vista'), findsOneWidget);
    expect(item('comida'), findsNothing);
    await tocar(tester, pedir);
    expect(find.text('Me surpreenda, sem restaurantes'), findsOneWidget);
  });

  testWidgets('só agendar conta como escolha; ver e abrir, não', (
    tester,
  ) async {
    final memoria = MemoriaFalsa(const Memoria(escolhas: {Tema.bar: 3}));
    final roteiros = RoteirosFalsos();
    final mapas = AppDeMapasFalso();
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar, comida]),
      memoria: memoria,
      mapas: mapas,
      roteiros: roteiros,
    );
    await conversar(tester);
    await tocar(tester, pedir);
    expect(
      find.textContaining(
        'Você costuma escolher bares; este é um restaurante.',
      ),
      findsOneWidget,
    );
    await tocar(tester, item('comida'));
    await tocar(tester, find.text('Como chegar'));
    await tocar(tester, find.byTooltip('Fechar'));
    expect(memoria.guardada.escolhas, {Tema.bar: 3});

    await tocar(tester, find.text('Agendar para outro dia'));
    expect(memoria.guardada.escolhas, {Tema.bar: 3});
    await tocar(tester, find.text('Dia'));
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Agendar roteiro').last);
    final marcado = roteiros.guardados.single;
    expect(marcado.paradas.single.lugar.id, 'comida');
    expect(marcado.favoritos, isFalse);
    expect(memoria.guardada.escolhas[Tema.restaurante], 3);
  });

  testWidgets('sem nada, oferece mudar e mostra até onde procurou', (
    tester,
  ) async {
    final lugares = LugaresFalsos([bar])
      ..longe = [
        lugarAberto('l1', Categoria.turismo, passo: 30),
        lugarAberto('l2', Categoria.restaurante, passo: 33),
      ];
    await abrirApp(
      tester,
      demo: false,
      lugares: lugares,
      favoritos: FavoritosFalsos([Favorito(bar, ficticio: false)]),
    );
    await conversar(tester);
    await tocar(tester, pedir);
    expect(lugares.raios.last, 5000);
    expect(find.textContaining('procurei até 5 km'), findsOneWidget);
    expect(item('l1'), findsOneWidget);

    await tocar(tester, find.text('Outra surpresa'));
    expect(
      find.textContaining('Não encontrei nada diferente por perto'),
      findsOneWidget,
    );
    expect(item('bar'), findsNothing);
    await tocar(tester, find.text('Me surpreenda, até 10 km'));
    expect(lugares.raios.last, 10000);
  });

  testWidgets('adulto escondido nunca entra; liberado, vem marcado', (
    tester,
  ) async {
    final adulto = lugarAberto('adulto', Categoria.balada, adulto: true);
    Future<void> abrir({required bool liberado}) async {
      await abrirApp(
        tester,
        demo: false,
        agora: emSaoPaulo(2026, 12, 27, 21, 30),
        lugares: LugaresFalsos([adulto])..longe = [adulto],
        preferencias: PreferenciasFalsas(FiltroLugares(adultos: liberado)),
      );
      await conversar(tester);
      await tocar(tester, pedir);
    }

    await abrir(liberado: false);
    expect(item('adulto'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await abrir(liberado: true);
    expect(item('adulto'), findsOneWidget);
    expect(find.textContaining('Lugar adulto.'), findsOneWidget);

    // Desligar depois também esconde o que já estava na conversa
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ItemLugar).first),
    );
    await container.read(preferenciasProvider.notifier).mudar(adultos: false);
    await tester.pumpAndSettle();
    expect(item('adulto'), findsNothing);
    expect(find.textContaining('Lugar adulto.'), findsNothing);
    expect(find.textContaining('você escolheu esconder'), findsOneWidget);
    expect(find.text('Agendar para outro dia'), findsNothing);
  });

  testWidgets('agendar não troca uma parada por um lugar conhecido', (
    tester,
  ) async {
    // Amanhã é segunda
    final semSegunda = lugarAberto(
      'novo',
      Categoria.restaurante,
      dias: const [2, 3, 4, 5, 6, 7],
    );
    final roteiros = RoteirosFalsos();
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([semSegunda, comida, bar]),
      viagens: ViagensFalsas([
        criarViagem('v', lugares: [(ponto: comida, ficticio: false)]),
      ]),
      roteiros: roteiros,
    );
    await conversar(tester);
    await tocar(tester, pedir);
    expect(item('novo'), findsOneWidget);
    await tocar(tester, find.text('Agendar para outro dia'));
    await tocar(tester, find.text('Dia'));
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Agendar roteiro').last);
    final marcado = roteiros.guardados.single;
    expect(marcado.surpresa, isTrue);
    expect(marcado.retiradas, 1);
    expect(marcado.paradas.single.lugar.id, 'bar');
  });

  testWidgets('sem rede para ir mais longe, mostra a falha', (tester) async {
    final lugares = LugaresFalsos();
    await abrirApp(tester, demo: false, lugares: lugares);
    await conversar(tester);
    lugares.resposta = const Erro(FalhaLugares('Sem rede.'));
    await tocar(tester, pedir);
    expect(find.text('Sem rede.'), findsOneWidget);
  });

  testWidgets('cabe em tela pequena a 200%, com o selo na demonstração', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(tester);
    await conversar(tester);
    await tocar(tester, find.byTooltip('Me surpreenda'));
    expect(find.byType(SeloDemonstracao), findsWidgets);
    esperarTextoInteiro(tester);
    await tocar(tester, find.byTooltip('Me surpreenda'));
    esperarTextoInteiro(tester);
  });
}
