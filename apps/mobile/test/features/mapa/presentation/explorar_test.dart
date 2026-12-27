import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/presentation/tela_explorar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets('explorar: escolher a cidade leva o mapa e as bolhas para lá', (
    tester,
  ) async {
    await abrirApp(tester);
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    expect(find.byType(TelaExplorar), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'rio de jan');
    await tester.pump();
    await tocar(tester, find.text('Rio de Janeiro').last);
    esperarNoMeio(tester, rio.centro);
    expect(find.text('Rio de Janeiro, RJ'), findsOneWidget);
    expect(find.text('Bar da Enseada'), findsWidgets);
    expect(find.text('Bar do Pátio'), findsNothing);

    await tocar(tester, find.text('Voltar para onde estou'));
    esperarNoMeio(tester, ondeEstou);
    expect(find.text('Perto de você'), findsOneWidget);
    expect(find.text('Voltar para onde estou'), findsNothing);
  });
}
