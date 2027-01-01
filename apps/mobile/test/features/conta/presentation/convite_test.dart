import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/conta/data/autenticacao_desligada.dart';
import 'package:kairos/features/conta/data/autenticacao_falsa.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/convite.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/tela_inicial.dart';

void main() {
  final convite = find.text('Entre na sua conta');

  testWidgets('sem conta, o app convida ao abrir, e dá para recusar', (
    tester,
  ) async {
    final guardado = ConviteFalso();
    await abrirApp(tester, demo: false, convite: guardado);
    await tester.pumpAndSettle();
    expect(convite, findsOneWidget);
    expect(find.textContaining('É opcional'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
    expect(guardado.recusou, isFalse, reason: 'volta na próxima abertura');
  });

  for (final (botao, titulo) in [
    ('Criar conta', 'Criar conta'),
    ('Entrar', 'Entrar'),
  ]) {
    testWidgets('"$botao" leva à tela, e voltar não repete o convite', (
      tester,
    ) async {
      await abrirApp(tester, demo: false, convite: ConviteFalso());
      await tester.pumpAndSettle();
      await tester.tap(find.text(botao));
      await tester.pumpAndSettle();
      expect(convite, findsNothing);
      expect(find.text(titulo), findsWidgets);
      expect(find.byType(TextField), findsAtLeast(2));
      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Configurações'), findsOneWidget);
      expect(convite, findsNothing);
    });
  }

  testWidgets('"Não mostrar de novo" vale para as próximas aberturas', (
    tester,
  ) async {
    final guardado = ConviteFalso();
    await abrirApp(tester, demo: false, convite: guardado);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Não mostrar de novo'));
    await tester.pumpAndSettle();
    expect(guardado.recusou, isTrue);
    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester, demo: false, convite: guardado);
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
  });

  testWidgets('com conta não convida, nem logo depois de sair dela', (
    tester,
  ) async {
    final autenticacao = AutenticacaoFalsa();
    await autenticacao.criar('ana@exemplo.com', 'senha-boa-1');
    await abrirApp(
      tester,
      demo: false,
      autenticacao: autenticacao,
      convite: ConviteFalso(),
    );
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
    await autenticacao.sair();
    await tester.pumpAndSettle();
    expect(convite, findsNothing, reason: 'quem saiu acabou de decidir');
  });

  testWidgets('sem contas no app ou na demonstração, não convida', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      autenticacao: const AutenticacaoDesligada(),
      convite: ConviteFalso(),
    );
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester, convite: ConviteFalso());
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
  });

  testWidgets('espera o mapa: não cobre o pedido de localização', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      localizacao: LocalizacaoFalsa(atual: PermissaoLocalizacao.naoConcedida),
      convite: ConviteFalso(),
    );
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
  });

  testWidgets('aberto pelo widget em outra tela, não a cobre', (tester) async {
    await abrirApp(
      tester,
      demo: false,
      convite: ConviteFalso(),
      telaInicial: TelaInicialFalsa(pedido: '/favoritos'),
    );
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
  });

  testWidgets('chegando tarde, não interrompe quem já digita', (tester) async {
    final guardado = ConviteFalso()..espera = Completer<void>();
    await abrirApp(tester, demo: false, convite: guardado);
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    guardado.espera!.complete();
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('chegando tarde, com a pessoa só olhando o mapa, convida', (
    tester,
  ) async {
    final guardado = ConviteFalso()..espera = Completer<void>();
    await abrirApp(tester, demo: false, convite: guardado);
    await tester.pumpAndSettle();
    expect(convite, findsNothing);
    guardado.espera!.complete();
    await tester.pumpAndSettle();
    expect(convite, findsOneWidget);
  });

  testWidgets('em inglês, a 200%, numa tela pequena, tudo cabe', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(
      tester,
      demo: false,
      convite: ConviteFalso(),
      lingua: const Locale('en'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Sign in to your account'), findsOneWidget);
    await tester.ensureVisible(find.text("Don't show again"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Don't show again"));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your account'), findsNothing);
  });
}
