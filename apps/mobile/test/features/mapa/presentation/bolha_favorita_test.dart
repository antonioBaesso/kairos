import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';

PontoInteresse _lugar(String nome, double metros) => PontoInteresse(
  id: 'osm-$nome',
  nome: nome,
  categoria: Categoria.bar,
  local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
);

void main() {
  final bar = _lugar('Bar', 900);
  final cafe = _lugar('Café', -900);
  Finder bolha(PontoInteresse l) =>
      find.byWidgetPredicate((w) => w is BolhaLugar && w.lugar.id == l.id);
  Finder coracao(PontoInteresse l) =>
      find.descendant(of: bolha(l), matching: find.byIcon(Icons.favorite));

  testWidgets('tocar no coração marca a bolha na hora, e tirar desmarca', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester, demo: false, lugares: LugaresFalsos([bar, cafe]));
    expect(coracao(bar), findsNothing);
    await tester.tap(bolha(bar));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pumpAndSettle();
    expect(coracao(bar), findsOneWidget);
    expect(coracao(cafe), findsNothing);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Bar, .*favorito')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Café, .*favorito')), findsNothing);

    await tester.tap(bolha(bar));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tirar dos favoritos'));
    await tester.pumpAndSettle();
    expect(coracao(bar), findsNothing);
    leitor.dispose();
  });

  testWidgets('os guardados já aparecem marcados ao abrir', (tester) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar, cafe]),
      favoritos: FavoritosFalsos([Favorito(cafe, ficticio: false)]),
    );
    await tester.pumpAndSettle();
    expect(coracao(cafe), findsOneWidget);
    expect(coracao(bar), findsNothing);
    // O coração não cobre o ícone da categoria nem sai da bolha
    final area = tester.getRect(bolha(cafe));
    final marca = tester.getRect(coracao(cafe));
    expect(area.contains(marca.topLeft), isTrue);
    expect(area.contains(marca.bottomRight), isTrue);
    expect(marca.bottom, lessThan(area.center.dy));
  });

  testWidgets('se não der para gravar, a marca volta atrás', (tester) async {
    final favoritos = FavoritosFalsos();
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      favoritos: favoritos,
    );
    favoritos.falha = const FalhaFavoritos('Sem espaço.');
    await tester.tap(bolha(bar));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pumpAndSettle();
    expect(coracao(bar), findsNothing);
  });

  testWidgets('favorito de demonstração não marca o lugar real', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      favoritos: FavoritosFalsos([Favorito(bar, ficticio: true)]),
    );
    await tester.pumpAndSettle();
    expect(coracao(bar), findsNothing);
  });
}
