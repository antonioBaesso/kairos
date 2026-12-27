import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('main abre o Kairos com a configuração da compilação', (
    tester,
  ) async {
    app.main();
    await tester.pump();

    expect(find.byType(KairosApp), findsOneWidget);
    expect(find.text('Kairos'), findsOneWidget);
    expect(find.text('Demonstração'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
