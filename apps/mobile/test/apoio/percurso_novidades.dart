import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/favoritos/presentation/tela_favoritos.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/pesquisa/painel_pesquisa.dart';
import 'package:kairos/features/mapa/presentation/tela_mapa.dart';
import 'package:kairos/features/roteiros/presentation/tela_roteiro.dart';
import 'package:material_ui/material_ui.dart';

import 'abrir_app.dart';
import 'assistente.dart';
import 'comentarios.dart';
import 'falsos.dart';
import 'favoritos.dart';
import 'roteiros.dart';
import 'tela_inicial.dart';
import 'voz.dart';

/// As funções do Plano v2 num caminho só, iguais no emulador e nos testes
/// comuns. Só os serviços de fora são falsos; o app é o inteiro.
Future<void> percorrerNovidades(WidgetTester tester) async {
  final bar = lugarAberto('bar', Categoria.bar);
  final cine = lugarAberto('cine', Categoria.cinema, passo: 3);
  final comida = lugarAberto('comida', Categoria.restaurante, passo: 6);
  final adulto = lugarAberto(
    'segredo',
    Categoria.balada,
    passo: 1,
    adulto: true,
  );
  final favoritos = FavoritosFalsos();
  final roteiros = RoteirosFalsos();
  final calendario = CalendarioFalso();
  final widget = TelaInicialFalsa();
  final voz = VozFalsa();
  final assistente = AssistenteFalso();
  final comentarios = ComentariosFalsos([comentario('a', apelido: 'Bia')]);

  Future<void> tocar(Finder alvo) async {
    // Só depois de a tela assentar se sabe se é preciso rolar
    await tester.pumpAndSettle();
    if (alvo.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(alvo);
      await tester.pumpAndSettle();
    }
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Finder bolha(String nome) =>
      find.byWidgetPredicate((w) => w is BolhaLugar && w.lugar.nome == nome);
  Finder botao(String nome) => find.widgetWithText(FilledButton, nome);
  Finder item(String nome) => find.widgetWithText(ItemLugar, nome);
  final pesquisa = find.descendant(
    of: find.byType(PainelPesquisa),
    matching: find.byType(TextField),
  );

  await abrirApp(
    tester,
    demo: false,
    lugares: LugaresFalsos([bar, cine, comida, adulto]),
    favoritos: favoritos,
    roteiros: roteiros,
    calendario: calendario,
    telaInicial: widget,
    voz: voz,
    assistente: assistente,
    comentarios: comentarios,
  );
  // O +18 começa proibido
  expect(bolha('Lugar segredo'), findsNothing);
  expect(widget.roteiros, isEmpty);

  // Favoritar e achar pela pesquisa
  await tocar(bolha('Lugar bar'));
  await tocar(find.byTooltip('Adicionar aos favoritos'));
  await tocar(find.byTooltip('Fechar'));
  await tocar(pesquisa);
  await tocar(find.text('Favoritos (1)'));
  expect(find.byType(TelaFavoritos), findsOneWidget);
  expect(find.text('Lugar bar'), findsOneWidget);
  await tocar(find.byTooltip('Voltar'));
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();

  // Montar o roteiro com o favorito
  await tocar(find.byTooltip('Perguntar ao assistente'));
  await tocar(find.text('Montar roteiro'));
  await tocar(botao('Montar roteiro'));
  await tocar(find.text('Usar favoritos'));
  expect(item('Lugar bar'), findsOneWidget);
  expect(find.textContaining('segredo'), findsNothing);

  // Agendar para terça
  await tocar(botao('Agendar para outro dia'));
  await tocar(find.text('Dia'));
  await tester.tap(find.text('29').last);
  await tocar(find.text('OK'));
  await tocar(botao('Agendar roteiro'));
  expect(find.byType(TelaRoteiro), findsOneWidget);
  final roteiro = roteiros.guardados.single;
  expect(roteiro.dia, (ano: 2026, mes: 12, dia: 29));
  expect(roteiro.paradas.map((p) => p.lugar.id), contains('bar'));

  // Exportar
  await tocar(find.text('Enviar ao calendário'));
  await tocar(find.text('Lugar bar').last);
  expect(calendario.abertos.single.titulo, 'Lugar bar');
  await tocar(find.byTooltip('Fechar').last);

  // Aparecer no widget, que abre o roteiro por cima do mapa
  expect(widget.roteiros.single['id'], roteiro.id);
  expect(widget.roteiros.single['quando'], startsWith('29/12/2026'));
  widget.tocar('/roteiros/${roteiro.id}');
  await tester.pumpAndSettle();
  expect(find.byType(TelaRoteiro), findsOneWidget);
  await tocar(find.byTooltip('Voltar'));
  expect(find.byType(TelaMapa), findsOneWidget);

  // Surpresa sem o adulto; sem favoritos, quem prova é surpresa_test.dart
  await tocar(find.byTooltip('Perguntar ao assistente'));
  await tocar(find.byTooltip('Me surpreenda'));
  expect(find.textContaining('segredo'), findsNothing);
  expect(item('Lugar cine'), findsWidgets);

  // Ditar: só sai ao enviar
  await tocar(find.byTooltip('Ditar mensagem'));
  voz
    ..dizer('um cinema')
    ..terminar();
  await tester.pumpAndSettle();
  expect(find.widgetWithText(TextField, 'um cinema'), findsOneWidget);
  expect(assistente.perguntas, isEmpty);
  await tocar(find.byTooltip('Enviar'));
  expect(assistente.perguntas.single, 'um cinema');
  await tocar(find.byTooltip('Voltar'));

  // Buscar por voz
  await tocar(find.byTooltip('Buscar por voz'));
  voz
    ..dizer('cinema')
    ..terminar();
  await tester.pumpAndSettle();
  expect(bolha('Lugar cine'), findsOneWidget);
  expect(bolha('Lugar bar'), findsNothing);
  await tocar(item('Lugar cine'));
  expect(find.byType(PainelLugar), findsOneWidget);

  // Comentar, editar e denunciar
  await tocar(find.text('Escrever um comentário'));
  await tester.enterText(
    find.widgetWithText(TextField, 'Comentário'),
    'Ótima sessão',
  );
  await tester.enterText(find.widgetWithText(TextField, 'Apelido'), 'Ana');
  await tocar(find.byType(Checkbox));
  await tocar(find.text('Publicar'));
  expect(find.text('Comentários (2)'), findsOneWidget);
  await tocar(find.text('Editar'));
  await tester.enterText(
    find.widgetWithText(TextField, 'Comentário'),
    'Ótima sala',
  );
  await tocar(find.text('Salvar'));
  expect(find.text('Ótima sala'), findsOneWidget);
  expect(find.text('Ótima sessão'), findsNothing);
  await tocar(find.text('Denunciar'));
  await tocar(find.text('Ofensa ou ódio'));
  expect(comentarios.denuncias.single.$1, 'a');
  expect(comentarios.denuncias.single.$2, MotivoDaDenuncia.ofensivo);
  expect(tester.takeException(), isNull);
}
