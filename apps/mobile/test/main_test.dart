import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/app/app.dart';
import 'package:kairos/main.dart' as app;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('main abre o Kairos com a configuração da compilação', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // No aparelho, o Flutter registra os pacotes antes do main
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    app.main();
    await tester.pump();

    expect(find.byType(KairosApp), findsOneWidget);
    expect(find.text('Kairos'), findsOneWidget);
    expect(find.text('Demo'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
