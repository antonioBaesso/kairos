import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/localizacao.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

void main() {
  testWidgets('deitada, a pessoa fica no meio do que a pesquisa não cobre', (
    tester,
  ) async {
    usarTela(tester, const Size(844, 390));
    await abrirApp(tester);
    final painel = tester.getRect(find.byType(PainelPesquisa));
    expect(
      tester.getCenter(find.text('Você')).dx,
      closeTo((painel.right + 844) / 2, 1),
    );
  });

  testWidgets('mapa em tela cheia, pessoa no centro e crédito visível', (
    tester,
  ) async {
    final imagens = ImagensFalsas();
    await abrirApp(tester, imagens: imagens);

    final tela = tester.getRect(find.byType(Scaffold));
    expect(tester.getRect(find.byType(FlutterMap)), tela);
    esperarNoMeio(tester, ondeEstou);
    expect(find.text('Você'), findsOneWidget);
    expect(
      find.text('© colaboradores do OpenStreetMap').hitTestable(),
      findsOneWidget,
    );
    expect(imagens.enderecos, isNotEmpty);
    expect(imagens.enderecos.first, startsWith('https://'));
  });

  testWidgets('explica e só depois pede a permissão', (tester) async {
    final servico = LocalizacaoFalsa(atual: PermissaoLocalizacao.naoConcedida);
    await abrirApp(tester, localizacao: servico);
    expect(find.text('Veja o que está perto de você'), findsOneWidget);
    expect(servico.chamadas, isEmpty);

    await tester.tap(find.text('Usar minha localização'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(servico.chamadas.first, 'pedido');
    expect(find.text('Você'), findsOneWidget);
  });

  testWidgets('permissão negada: escolhe a cidade e o mapa vai para lá', (
    tester,
  ) async {
    await abrirApp(
      tester,
      localizacao: LocalizacaoFalsa(
        atual: PermissaoLocalizacao.naoConcedida,
        resposta: PermissaoLocalizacao.naoConcedida,
      ),
    );
    await tester.tap(find.text('Usar minha localização'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Escolha uma cidade'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'rio de jan');
    await tester.pump();
    await tester.tap(find.text('Rio de Janeiro'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.pumpAndSettle();
    esperarNoMeio(tester, const Coordenada(-22.9511, -43.1809));
    expect(find.text('Rio de Janeiro, RJ'), findsOneWidget);
    expect(find.text('Você'), findsNothing);
  });

  testWidgets('dá para escolher a cidade sem responder ao pedido', (
    tester,
  ) async {
    final servico = LocalizacaoFalsa(atual: PermissaoLocalizacao.naoConcedida);
    await abrirApp(tester, localizacao: servico);
    await tester.tap(find.text('Escolher uma cidade'));
    await tester.pump();
    expect(find.text('São Paulo'), findsOneWidget);
    expect(servico.chamadas, isEmpty);
  });

  for (final (nome, servico, botao, chamada) in [
    (
      'negada para sempre',
      LocalizacaoFalsa(atual: PermissaoLocalizacao.negadaParaSempre),
      'Abrir ajustes do app',
      'ajustes do app',
    ),
    (
      'GPS desligado',
      LocalizacaoFalsa(ligado: false),
      'Ligar a localização',
      'ajustes de localização',
    ),
  ]) {
    testWidgets('$nome: cidades e atalho para os ajustes', (tester) async {
      await abrirApp(tester, localizacao: servico);
      expect(find.text('Escolha uma cidade'), findsOneWidget);
      expect(find.text('São Paulo'), findsOneWidget);
      await tester.tap(find.text(botao));
      expect(servico.chamadas, [chamada]);
    });
  }

  testWidgets('voltar dos ajustes abre o mapa sozinho', (tester) async {
    final servico = LocalizacaoFalsa(ligado: false);
    await abrirApp(tester, localizacao: servico);

    servico.ligado = true;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Você'), findsOneWidget);
  });

  testWidgets('a busca continua escrita depois de rolar a lista', (
    tester,
  ) async {
    await abrirApp(tester, localizacao: LocalizacaoFalsa(ligado: false));
    await tester.enterText(find.byType(TextField), 'a');
    await tester.pump();
    final lista = find.byType(ListView);
    await tester.fling(lista, const Offset(0, -2000), 4000);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(TextField), findsNothing);

    for (var i = 0; i < 8; i++) {
      await tester.drag(lista, const Offset(0, 600));
      await tester.pump();
    }
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      'a',
    );
  });

  testWidgets('trocar o ponto leva o mapa aberto para lá', (tester) async {
    await abrirApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FlutterMap)),
    );
    final rio = container
        .read(repositorioCidadesProvider)
        .buscar('rio de janeiro')
        .single;
    container.read(localAtualProvider.notifier).escolherCidade(rio);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    esperarNoMeio(tester, rio.centro);
    expect(find.text('Rio de Janeiro, RJ'), findsOneWidget);
  });

  testWidgets('enquanto procura, dá para escolher uma cidade', (tester) async {
    final servico = LocalizacaoFalsa()..espera = Completer<void>();
    await abrirApp(tester, localizacao: servico);
    await tester.tap(find.text('Escolher uma cidade'));
    await tester.pump();
    expect(find.text('Escolha uma cidade'), findsOneWidget);
  });

  testWidgets('leitor de tela: campo com nome e falha anunciada', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester, localizacao: LocalizacaoFalsa(ligado: false));
    await tester.enterText(find.byType(TextField), 'rio');
    await tester.pump();
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isA<SemanticsNode>().having(
        (n) => n.label,
        'label',
        contains('Buscar cidade'),
      ),
    );
    expect(
      tester.getSemantics(
        find.text('A localização do aparelho está desligada.'),
      ),
      isSemantics(
        label: 'A localização do aparelho está desligada.',
        isLiveRegion: true,
        isHeader: false,
      ),
    );
    leitor.dispose();
  });

  testWidgets('busca de cidade sem resultado avisa', (tester) async {
    await abrirApp(tester, localizacao: LocalizacaoFalsa(ligado: false));
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('Nenhuma cidade encontrada com "xyz".'), findsOneWidget);
  });

  for (final (nome, servico) in [
    ('mapa', LocalizacaoFalsa()),
    ('explicação', LocalizacaoFalsa(atual: PermissaoLocalizacao.naoConcedida)),
    ('cidades', LocalizacaoFalsa(ligado: false)),
  ]) {
    testWidgets('$nome: cabe em tela pequena com texto a 200%', (tester) async {
      usarTela(tester, const Size(320, 480), texto: 2);
      await abrirApp(tester, localizacao: servico);
      esperarTextoInteiro(tester);
    });
  }
}
