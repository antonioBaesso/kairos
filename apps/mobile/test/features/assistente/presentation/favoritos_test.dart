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
