import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/tema/medidas.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/favoritos/presentation/tela_favoritos.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/preferencias.dart';
import '../../../apoio/viagens.dart';

void main() {
  final campo = find.descendant(
    of: find.byType(PainelPesquisa),
    matching: find.byType(TextField),
  );
  final adicionar = find.byTooltip('Adicionar aos favoritos');
  final tirar = find.byTooltip('Tirar dos favoritos');
  final painel = find.byType(PainelLugar);

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    // Rolar sem precisar põe a foto do painel embaixo do botão de fechar
    if (alvo.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(alvo);
    }
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirFavoritos(WidgetTester tester, int quantos) async {
    await tocar(tester, campo);
    await tocar(tester, find.text('Favoritos ($quantos)'));
    expect(find.byType(TelaFavoritos), findsOneWidget);
  }

  testWidgets('coração marca, continua ao reabrir o app, e desmarca', (
    tester,
  ) async {
    final aparelho = FavoritosFalsos();
    await abrirApp(tester, favoritos: aparelho);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, adicionar);
    expect(tirar, findsOneWidget);
    expect(aparelho.guardados.single.ponto.nome, 'Bar do Pátio');

    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester, favoritos: aparelho);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, tirar);
    expect(adicionar, findsOneWidget);
    expect(aparelho.guardados, isEmpty);
  });

  testWidgets('se não gravar, o coração volta e o motivo aparece', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    final aparelho = FavoritosFalsos();
    await abrirApp(tester, favoritos: aparelho);
    await tocar(tester, find.text('Bar do Pátio'));
    aparelho.falha = const FalhaFavoritos('Sem espaço no aparelho.');
    await tocar(tester, adicionar);
    expect(adicionar, findsOneWidget);
    final recado = find.text('Sem espaço no aparelho.');
    expect(recado.hitTestable(), findsOneWidget);
    expect(
      tester.getSemantics(recado),
      isSemantics(label: 'Sem espaço no aparelho.', isLiveRegion: true),
    );
    leitor.dispose();
  });

  testWidgets('a pesquisa leva à lista, que abre o painel e remove', (
    tester,
  ) async {
    final aparelho = FavoritosFalsos();
    await abrirApp(tester, favoritos: aparelho);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, adicionar);
    await tocar(tester, find.byTooltip('Fechar'));
    await abrirFavoritos(tester, 1);
    expect(find.text('Demonstração'), findsOneWidget);
    expect(find.textContaining('Bar · 160 m'), findsOneWidget);

    await tocar(tester, find.text('Bar do Pátio'));
    expect(painel, findsOneWidget);
    await tocar(tester, find.byTooltip('Fechar'));

    aparelho.falha = const FalhaFavoritos('Sem espaço no aparelho.');
    await tocar(tester, find.text('Remover'));
    expect(find.text('Sem espaço no aparelho.'), findsOneWidget);
    expect(find.text('Bar do Pátio'), findsOneWidget);

    aparelho.falha = null;
    await tocar(tester, find.text('Remover'));
    expect(find.text('Bar do Pátio'), findsNothing);
    expect(find.text('Nenhum favorito ainda'), findsOneWidget);
    expect(find.textContaining('toque no coração'), findsOneWidget);
    expect(aparelho.guardados, isEmpty);
  });

  testWidgets('sem conexão, o de outra cidade abre, e o mapa vai até ele', (
    tester,
  ) async {
    final parque = Favorito(
      PontoInteresse(
        id: 'osm-w1',
        nome: 'Parque da Orla',
        categoria: Categoria.turismo,
        local: enseada.local,
        endereco: 'Praia de Botafogo',
      ),
      ficticio: false,
    );
    final lugares = LugaresFalsos()
      ..resposta = const Erro(FalhaLugares('Sem conexão com a internet.'));
    await abrirApp(
      tester,
      demo: false,
      lugares: lugares,
      favoritos: FavoritosFalsos([parque]),
    );
    await abrirFavoritos(tester, 1);
    await tocar(tester, find.text('Parque da Orla'));
    expect(
      find.descendant(of: painel, matching: find.text('Praia de Botafogo')),
      findsOneWidget,
    );
    await tocar(tester, find.byTooltip('Fechar'));

    await tocar(tester, find.text('Ver no mapa'));
    expect(find.byType(TelaFavoritos), findsNothing);
    expect(painel, findsOneWidget);
    await tocar(tester, find.byTooltip('Fechar'));
    expect(find.byType(TelaMapa), findsOneWidget);
    expect(find.text('Parque da Orla, favorito'), findsOneWidget);
    esperarNoMeio(tester, enseada.local);
  });

  testWidgets('adulto escondido não aparece nem conta; volta ao religar', (
    tester,
  ) async {
    final aparelho = FavoritosFalsos([clubeAdulto, enseadaFavorita]);
    final preferencias = PreferenciasFalsas();
    await abrirApp(tester, favoritos: aparelho, preferencias: preferencias);
    await abrirFavoritos(tester, 1);
    expect(find.text('Clube Reservado'), findsNothing);
    expect(find.text('Bar da Enseada'), findsOneWidget);
    expect(aparelho.guardados, hasLength(2));

    await tester.pumpWidget(const SizedBox());
    preferencias.guardadas = const FiltroLugares(adultos: true);
    await abrirApp(tester, favoritos: aparelho, preferencias: preferencias);
    await abrirFavoritos(tester, 2);
    // O do Rio fica mais longe
    expect(
      tester.getTopLeft(find.text('Clube Reservado')).dy,
      lessThan(tester.getTopLeft(find.text('Bar da Enseada')).dy),
    );
  });

  testWidgets('o nome do adulto não fica no mapa depois de escondido', (
    tester,
  ) async {
    await abrirApp(
      tester,
      favoritos: FavoritosFalsos([clubeAdulto]),
      preferencias: PreferenciasFalsas(const FiltroLugares(adultos: true)),
    );
    await abrirFavoritos(tester, 1);
    await tocar(tester, find.text('Ver no mapa'));
    expect(find.text('Clube Reservado'), findsOneWidget);
    await tocar(tester, find.byTooltip('Fechar'));
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Mostrar lugares adultos'));
    await tocar(tester, find.byTooltip('Voltar'));
    expect(find.text('Lugar guardado, favorito'), findsOneWidget);
    expect(find.textContaining('Clube Reservado'), findsNothing);
    await tocar(tester, campo);
    expect(find.text('Favoritos (0)'), findsOneWidget);
  });

  testWidgets('sem localização, a lista abre, por nome e sem distância', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final outro = Favorito(
      const PontoInteresse(
        id: 'demo-a',
        nome: 'Adega',
        categoria: Categoria.bar,
        local: ondeEstou,
      ),
      ficticio: true,
    );
    await abrirApp(
      tester,
      localizacao: LocalizacaoFalsa(ligado: false),
      favoritos: FavoritosFalsos([enseadaFavorita, outro]),
    );
    await tocar(tester, find.text('Favoritos (2)'));
    esperarTextoInteiro(tester);
    expect(find.textContaining(' km'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Adega')).dy,
      lessThan(tester.getTopLeft(find.text('Bar da Enseada')).dy),
    );
    await tocar(tester, find.text('Ver no mapa').first);
    expect(find.byType(TelaMapa), findsOneWidget);
    expect(painel, findsOneWidget);
  });

  testWidgets('enquanto lê, espera; se falhar, explica e tenta de novo', (
    tester,
  ) async {
    final aparelho = FavoritosFalsos([enseadaFavorita])
      ..falha = const FalhaFavoritos('Não deu para abrir.')
      ..leitura = Completer<void>();
    await abrirApp(tester, favoritos: aparelho);
    await tocar(tester, campo);
    // Ainda não sabe quantos são
    await tester.tap(find.text('Favoritos'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    aparelho.leitura!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Não deu para abrir.'), findsOneWidget);
    aparelho.falha = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(find.text('Bar da Enseada'), findsOneWidget);
  });

  testWidgets('o leitor de tela sabe de qual lugar é cada botão', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester, favoritos: FavoritosFalsos([enseadaFavorita]));
    await abrirFavoritos(tester, 1);
    for (final nome in [
      'Ver Bar da Enseada no mapa',
      'Remover Bar da Enseada dos favoritos',
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(nome)),
        isSemantics(label: nome, isButton: true, hasTapAction: true),
      );
    }
    expect(
      find.bySemanticsLabel(RegExp(r'^Bar da Enseada\n.*quilômetros')),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    leitor.dispose();
  });

  for (final tema in Brightness.values) {
    testWidgets('dá para ler no tema ${tema.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = tema;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await abrirApp(tester, favoritos: FavoritosFalsos([enseadaFavorita]));
      await abrirFavoritos(tester, 1);
      for (final texto in [
        find.text('Bar da Enseada'),
        find.textContaining('Praia de Botafogo'),
        find.text('Ver no mapa'),
      ]) {
        await expectLater(
          tester,
          meetsGuideline(
            CustomMinimumContrastGuideline(finder: texto, minimumRatio: 4.5),
          ),
        );
      }
    });
  }

  for (final tela in const [Size(320, 568), Size(568, 320), Size(390, 844)]) {
    testWidgets('$tela a 200%, com teclado: acha, abre e lê tudo', (
      tester,
    ) async {
      usarTela(tester, tela, texto: 2);
      await abrirApp(tester, favoritos: FavoritosFalsos([enseadaFavorita]));
      await tester.tap(campo);
      tester.view.viewInsets = FakeViewPadding(bottom: tela.height * 0.45);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final comTexto = find.text('Favoritos (1)').hitTestable();
      final soIcone = find.byTooltip('Favoritos (1)').hitTestable();
      final atalho = comTexto.evaluate().isEmpty ? soIcone : comTexto;
      expect(atalho, findsOneWidget);
      await tester.tap(atalho);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      esperarTextoInteiro(tester);
      await tocar(tester, find.text('Bar da Enseada'));
      esperarTextoInteiro(tester);
      expect(tirar, findsOneWidget);
      expect(tester.getSize(tirar).height, greaterThanOrEqualTo(alvoDeToque));
      expect(
        tester
            .getRect(tirar)
            .overlaps(tester.getRect(find.byTooltip('Fechar'))),
        isFalse,
      );
    });
  }
}
