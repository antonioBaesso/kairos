import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../apoio/abrir_app.dart';
import '../../apoio/assistente.dart';
import '../../apoio/falsos.dart';
import '../../apoio/preferencias.dart';

PontoInteresse _lugar(
  String nome,
  double norte, {
  bool foto = false,
  bool adulto = false,
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: Categoria.bar,
  local: Coordenada(ondeEstou.lat + norte, ondeEstou.lng),
  foto: foto ? Uri.parse('demo:bar') : null,
  adulto: adulto,
);

void main() {
  final lugares = [
    _lugar('Com foto', 0.008, foto: true),
    _lugar('Sem foto', -0.008),
    _lugar('Só adultos', 0.016, adulto: true),
  ];
  final semFoto = find.widgetWithText(
    SwitchListTile,
    'Sugerir lugares sem foto',
  );
  final adultos = find.widgetWithText(
    SwitchListTile,
    'Mostrar lugares adultos',
  );

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester tester) =>
      tocar(tester, find.byTooltip('Configurações'));
  Future<void> voltar(WidgetTester tester) =>
      tocar(tester, find.byTooltip('Voltar'));

  testWidgets('lugar adulto só aparece depois de confirmar a idade', (
    tester,
  ) async {
    final aparelho = PreferenciasFalsas();
    await abrirApp(
      tester,
      lugares: LugaresFalsos(lugares),
      preferencias: aparelho,
    );
    expect(find.text('Sem foto'), findsOneWidget);
    expect(find.text('Só adultos'), findsNothing);

    await abrir(tester);
    await tocar(tester, adultos);
    await tocar(tester, find.text('Cancelar'));
    expect(aparelho.guardadas.adultos, isFalse);

    await tocar(tester, adultos);
    await tocar(tester, find.text('Tenho 18 ou mais'));
    expect(aparelho.guardadas.adultos, isTrue);
    await voltar(tester);
    expect(find.text('Só adultos'), findsOneWidget);

    // Desligar não pergunta nada
    await abrir(tester);
    await tocar(tester, adultos);
    await voltar(tester);
    expect(find.text('Só adultos'), findsNothing);
  });

  testWidgets('sem foto: some do mapa e do assistente, não da pesquisa', (
    tester,
  ) async {
    final assistente = AssistenteFalso();
    await abrirApp(
      tester,
      lugares: LugaresFalsos(lugares),
      assistente: assistente,
    );
    await abrir(tester);
    await tocar(tester, semFoto);
    await voltar(tester);
    expect(find.text('Com foto'), findsOneWidget);
    expect(find.text('Sem foto'), findsNothing);

    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    await tocar(tester, find.text('Onde comer agora?'));
    expect(assistente.contexto!.lugares.map((l) => l.nome), ['Com foto']);
    await voltar(tester);

    await tester.enterText(find.byType(TextField), 'sem foto');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('1 resultado'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'adultos');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('1 resultado'), findsNothing);
  });

  testWidgets('se as escolhas esconderem tudo, o mapa diz por quê', (
    tester,
  ) async {
    await abrirApp(
      tester,
      lugares: LugaresFalsos([_lugar('Sem foto', 0.008)]),
      preferencias: PreferenciasFalsas(const FiltroLugares(semFoto: false)),
    );
    expect(find.textContaining('Suas configurações escondem'), findsOneWidget);
  });

  testWidgets('falha ao guardar aparece, e a escolha volta', (tester) async {
    await abrirApp(tester, preferencias: PreferenciasFalsas()..falhar = true);
    await abrir(tester);
    await tocar(tester, semFoto);
    expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(semFoto).value, isTrue);
  });

  testWidgets('tudo inteiro em tela pequena com texto a 200%', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(tester);
    await abrir(tester);
    esperarTextoInteiro(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tocar(tester, adultos);
    esperarTextoInteiro(tester);
  });
}
