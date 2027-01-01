import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final fav = lugarAberto('fav', Categoria.bar, passo: 2);
  final pergunta = find.text('Quer usar seus favoritos neste roteiro?');

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> pedir(
    WidgetTester tester, {
    PontoInteresse? favorito,
    List<PontoInteresse>? lugares,
    RoteirosFalsos? roteiros,
  }) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos(lugares ?? [bar, fav]),
      favoritos: FavoritosFalsos([Favorito(favorito ?? fav, ficticio: false)]),
      roteiros: roteiros,
    );
    await tester.tap(find.byTooltip('Perguntar ao assistente'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Montar roteiro'));
    await tocar(tester, find.widgetWithText(FilledButton, 'Montar roteiro'));
  }

  testWidgets('usar põe o favorito no roteiro', (tester) async {
    await pedir(tester);
    expect(pergunta, findsOneWidget);
    expect(find.byType(ItemLugar), findsNothing);
    await tocar(tester, find.text('Usar favoritos'));
    expect(pergunta, findsNothing);
    expect(find.widgetWithText(ItemLugar, 'Lugar fav'), findsOneWidget);
  });

  testWidgets('não usar deixa o favorito de fora', (tester) async {
    await pedir(tester);
    await tocar(tester, find.text('Não usar'));
    expect(find.widgetWithText(ItemLugar, 'Lugar bar'), findsOneWidget);
    expect(find.widgetWithText(ItemLugar, 'Lugar fav'), findsNothing);
  });

  testWidgets('fechar a pergunta cancela', (tester) async {
    await pedir(tester);
    await tocar(tester, find.byTooltip('Cancelar roteiro'));
    expect(find.text('Tudo bem, não montei o roteiro.'), findsOneWidget);
    expect(find.byType(ItemLugar), findsNothing);
  });

  testWidgets('favorito adulto escondido não é contado nem oferecido', (
    tester,
  ) async {
    final adulto = lugarAberto('fav', Categoria.bar, adulto: true);
    await pedir(tester, favorito: adulto, lugares: [bar, adulto]);
    expect(pergunta, findsNothing);
    expect(find.widgetWithText(ItemLugar, 'Lugar bar'), findsOneWidget);
    expect(find.textContaining('Lugar fav'), findsNothing);
  });

  testWidgets('no dia em que o favorito fecha, pergunta antes de trocar', (
    tester,
  ) async {
    // Amanhã é segunda
    final semSegunda = lugarAberto(
      'fav',
      Categoria.bar,
      dias: const [2, 3, 4, 5, 6, 7],
    );
    final aparelho = RoteirosFalsos();
    await pedir(
      tester,
      favorito: semSegunda,
      lugares: [semSegunda, lugarAberto('bar', Categoria.bar, passo: 12)],
      roteiros: aparelho,
    );
    await tocar(tester, find.text('Usar favoritos'));
    await tocar(tester, find.text('Agendar para outro dia'));
    await tocar(tester, find.text('Dia'));
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Agendar roteiro').last);
    expect(find.textContaining('Nenhum dos seus favoritos'), findsOneWidget);
    expect(aparelho.guardados, isEmpty);
    await tocar(tester, find.text('Seguir sem favoritos'));
    expect(aparelho.guardados.single.paradas.first.lugar.id, 'bar');
    expect(aparelho.guardados.single.favoritos, isTrue);

    // Recalcular parte do pedido original, e pergunta de novo
    final antes = aparelho.guardados.single;
    await tocar(tester, find.text('Recalcular'));
    expect(find.textContaining('Nenhum dos seus favoritos'), findsOneWidget);
    expect(aparelho.guardados.single, antes);
    await tocar(tester, find.text('Seguir sem favoritos'));
    expect(find.textContaining('Nenhum dos seus favoritos'), findsNothing);
    expect(aparelho.guardados.single.paradas.first.lugar.id, 'bar');
  });

  testWidgets('reagendar logo ao abrir o app espera ler os favoritos', (
    tester,
  ) async {
    final semSegunda = lugarAberto(
      'bar',
      Categoria.bar,
      dias: const [2, 3, 4, 5, 6, 7],
    );
    final leitura = Completer<void>();
    final aparelho = RoteirosFalsos([
      marcado(
        '1',
        emSaoPaulo(2026, 12, 29, 19),
        [semSegunda],
        ficticio: false,
        favoritos: false,
      ),
    ]);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([
        semSegunda,
        fav,
        lugarAberto('outro', Categoria.bar, passo: 9),
      ]),
      favoritos: FavoritosFalsos([Favorito(fav, ficticio: false)])
        ..leitura = leitura,
      roteiros: aparelho,
    );
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tocar(tester, find.text('Meus roteiros'));
    await tocar(tester, find.text('Bar'));
    await tocar(tester, find.text('Reagendar'));
    await tocar(tester, find.text('Dia'));
    await tocar(tester, find.text('28').last);
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Reagendar roteiro').last);
    leitura.complete();
    await tester.pumpAndSettle();
    expect(aparelho.guardados.single.paradas.single.lugar.id, 'outro');
  });

  testWidgets('a pergunta cabe inteira em tela pequena a 200%', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await pedir(tester);
    expect(pergunta, findsOneWidget);
    await tester.ensureVisible(find.text('Não usar'));
    await tester.pumpAndSettle();
    esperarTextoInteiro(tester);
    for (final b in ['Usar favoritos', 'Não usar']) {
      expect(
        tester.getSize(find.widgetWithText(FilledButton, b)).height,
        greaterThanOrEqualTo(48),
      );
    }
  });
}
