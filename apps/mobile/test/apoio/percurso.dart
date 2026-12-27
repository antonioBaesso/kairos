import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/presentation/botao_assistente.dart';
import 'package:kairos/features/assistente/presentation/tela_assistente.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/viagens/domain/viagem.dart';
import 'package:material_ui/material_ui.dart';

import 'abrir_app.dart';
import 'falsos.dart';

/// O caminho principal do app, igual no emulador e nos testes comuns.
///
/// A localização e as imagens do mapa são falsas: o resultado não depende da
/// internet nem do aparelho. Devolve a viagem que ficou guardada.
Future<Viagem> percorrerApp(WidgetTester tester) async {
  Future<void> tocar(Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> fecharPainel(String lugar) async {
    final painel = find.byType(PainelLugar);
    expect(
      find.descendant(of: painel, matching: find.text(lugar)),
      findsOneWidget,
    );
    await tocar(find.byTooltip('Fechar').last);
    expect(painel, findsNothing);
  }

  // Abrir
  final viagens = ViagensFalsas();
  await abrirApp(tester, viagens: viagens);
  expect(find.text('Demonstração'), findsOneWidget);
  expect(find.text('Perto de você'), findsOneWidget);

  // Tocar na bolha
  final bolhas = find.byType(BolhaLugar);
  Finder bolha(String nome) =>
      find.byWidgetPredicate((w) => w is BolhaLugar && w.lugar.nome == nome);
  expect(bolhas, findsAtLeastNWidgets(3));
  await tocar(bolha('Bar do Pátio'));
  await fecharPainel('Bar do Pátio');

  // Pesquisar
  final pesquisa = find.byType(PainelPesquisa);
  await tester.enterText(
    find.descendant(of: pesquisa, matching: find.byType(TextField)),
    'cinema',
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  expect(find.text('1 resultado'), findsOneWidget);
  expect(bolhas, findsOneWidget);
  await tocar(
    find.descendant(of: pesquisa, matching: find.text('Cine Aurora')),
  );
  await fecharPainel('Cine Aurora');
  await tocar(find.byTooltip('Limpar busca'));
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  // Explorar outra cidade
  await tocar(find.byTooltip('Explorar outro lugar'));
  await tester.enterText(find.byType(TextField), 'rio de jan');
  await tester.pumpAndSettle();
  await tocar(find.text('Rio de Janeiro').last);
  expect(find.text('Rio de Janeiro, RJ'), findsOneWidget);
  final enseada = bolha('Bar da Enseada');
  expect(enseada, findsOneWidget);

  // Salvar na viagem, criada ali mesmo
  await tocar(enseada);
  await tocar(find.text('Guardar em viagem'));
  await tocar(find.text('Nova viagem'));
  await tester.enterText(find.byType(TextField), 'Verão no Rio');
  await tester.pumpAndSettle();
  await tocar(find.text('Destino'));
  await tocar(find.text('Rio de Janeiro').last);
  for (final (campo, dia) in const [('Ida', '28'), ('Volta', '30')]) {
    await tocar(find.text(campo));
    await tester.tap(find.text(dia).last);
    await tocar(find.text('OK'));
  }
  await tocar(find.text('Salvar viagem'));
  expect(viagens.guardadas, hasLength(1));
  await tocar(find.byTooltip('Fechar').last);
  expect(find.text('Guardado em viagem'), findsOneWidget);
  await fecharPainel('Bar da Enseada');

  // Perguntar ao assistente
  await tocar(find.byType(BotaoAssistente));
  await tocar(find.text('O que fazer hoje à noite?'));
  expect(find.textContaining('Modo básico'), findsOneWidget);
  final sugestoes = find.byType(ItemLugar);
  expect(sugestoes, findsAtLeastNWidgets(1));
  await tocar(sugestoes.first);
  expect(find.byType(PainelLugar), findsOneWidget);
  await tocar(find.byTooltip('Fechar'));
  expect(find.byType(TelaAssistente), findsOneWidget);
  await tocar(find.byTooltip('Voltar'));

  // Voltar para onde estou
  await tocar(find.text('Voltar para onde estou'));
  expect(find.text('Perto de você'), findsOneWidget);
  return viagens.guardadas.single;
}
