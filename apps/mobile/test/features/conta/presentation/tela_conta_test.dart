import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/conta/data/autenticacao_desligada.dart';
import 'package:kairos/features/conta/domain/autenticacao.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    Autenticacao? autenticacao,
    Locale lingua = const Locale('pt', 'BR'),
  }) async {
    await abrirApp(tester, autenticacao: autenticacao, lingua: lingua);
    final en = lingua.languageCode == 'en';
    await tester.tap(find.byTooltip(en ? 'Settings' : 'Configurações'));
    await tester.pumpAndSettle();
    final linha = find.text(en ? 'Account' : 'Conta');
    await tester.scrollUntilVisible(linha, 200);
    await tester.ensureVisible(linha);
    await tester.pumpAndSettle();
    await tester.tap(linha);
    await tester.pumpAndSettle();
  }

  testWidgets('sem provedor, explica, e o app continua usável', (tester) async {
    await abrir(tester, autenticacao: const AutenticacaoDesligada());
    expect(find.text('Contas desligadas'), findsOneWidget);
    expect(find.textContaining('funciona sem elas'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Configurações'), findsOneWidget);
  });

  testWidgets('em inglês, a 200%, numa tela pequena', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrir(
      tester,
      autenticacao: const AutenticacaoDesligada(),
      lingua: const Locale('en'),
    );
    expect(find.text('Accounts are off'), findsOneWidget);
    esperarTextoInteiro(tester);
  });

  testWidgets('quem não entrou sabe que não precisa', (tester) async {
    await abrir(tester);
    expect(find.text('Você não entrou numa conta'), findsOneWidget);
  });
}
