import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/atalho.dart';
import 'package:kairos/core/widgets/selo_demonstracao.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/visitados/data/visitados_no_aparelho.dart';
import 'package:kairos/features/visitados/domain/visita.dart';
import 'package:kairos/features/visitados/presentation/tela_visitados.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../apoio/abrir_app.dart';
import '../../apoio/falsos.dart';
import '../../apoio/preferencias.dart';
import '../../apoio/roteiros.dart';
import '../../apoio/visitados.dart';

final class _SemDisco extends InMemorySharedPreferencesAsync {
  _SemDisco() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'disco');

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'disco');
}

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final vista = lugarAberto('vista', Categoria.turismo, passo: 6);
  final comida = lugarAberto('comida', Categoria.restaurante, passo: 12);
  final clube = lugarAberto('clube', Categoria.balada, adulto: true);
  Visita visita(PontoInteresse lugar, int dia, {bool ficticio = false}) =>
      Visita(lugar, ficticio: ficticio, marcada: emSaoPaulo(2026, 12, dia, 12));

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrirHistorico(WidgetTester tester) async {
    await tocar(tester, find.text('Explorar'));
    await tocar(tester, find.text('Lugares visitados'));
    expect(find.byType(TelaVisitados), findsOneWidget);
  }

  group('no aparelho', () {
    VisitadosNoAparelho abrir() =>
        VisitadosNoAparelho(SharedPreferencesAsync());

    test('ao reabrir o app, continua lá, inteiro', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      expect((await abrir().ler() as Ok<List<Visita>>).valor, isEmpty);
      final visitas = [
        visita(bar, 20),
        visita(clube, 21),
        visita(vista, 22, ficticio: true),
      ];
      expect(await abrir().gravar(visitas), isA<Ok<void>>());
      final lidas = (await abrir().ler() as Ok<List<Visita>>).valor;
      expect(lidas.map((v) => v.chave), visitas.map((v) => v.chave));
      expect(lidas.map((v) => v.ponto), visitas.map((v) => v.ponto));
      for (final (i, v) in lidas.indexed) {
        expect(v.marcada.isAtSameMomentAs(visitas[i].marcada), isTrue);
      }
    });

    test('estragado ou sem disco, avisa', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'visitados': '[{"id":1}]'});
      expect(await abrir().ler(), isA<Erro<List<Visita>>>());
      SharedPreferencesAsyncPlatform.instance = _SemDisco();
      expect(await abrir().ler(), isA<Erro<List<Visita>>>());
      expect(await abrir().gravar(const []), isA<Erro<void>>());
    });
  });

  test('do marcado por último ao primeiro, sem adulto nem demonstração', () {
    final todas = [
      visita(bar, 20),
      visita(vista, 22),
      visita(clube, 23),
      visita(comida, 24, ficticio: true),
    ];
    List<String> ids({required bool adultos}) => [
      for (final v in visitasVisiveis(
        todas,
        filtro: FiltroLugares(adultos: adultos),
        demonstracao: false,
      ))
        v.ponto.id,
    ];
    expect(ids(adultos: false), ['vista', 'bar']);
    expect(ids(adultos: true), ['clube', 'vista', 'bar']);
  });

  testWidgets('marcar no painel põe no histórico; tocar de novo tira', (
    tester,
  ) async {
    final visitados = VisitadosFalsos();
    await abrirApp(tester, visitados: visitados);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, find.text('Já fui aqui'));
    expect(visitados.guardados.single.ponto.nome, 'Bar do Pátio');
    expect(visitados.guardados.single.ficticio, isTrue);
    expect(find.text('Você já foi · Marcado em 27/12/2026'), findsOneWidget);

    await tocar(tester, find.textContaining('Você já foi'));
    expect(visitados.guardados, isEmpty);
    expect(find.text('Já fui aqui'), findsOneWidget);

    // Sem conseguir gravar, não finge que marcou
    visitados.falha = const FalhaVisitados('Sem espaço.');
    await tocar(tester, find.text('Já fui aqui'));
    expect(find.text('Sem espaço.'), findsOneWidget);
    expect(find.text('Já fui aqui'), findsOneWidget);
  });

  testWidgets('a lista abre o lugar, remove e apaga tudo depois de confirmar', (
    tester,
  ) async {
    final visitados = VisitadosFalsos([
      visita(bar, 20),
      visita(vista, 22),
      visita(clube, 23),
    ]);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      visitados: visitados,
    );
    await abrirHistorico(tester);
    expect(find.text('Lugar clube'), findsNothing);
    expect(find.byType(SeloDemonstracao), findsNothing);
    expect(find.textContaining('Marcado em 20/12/2026'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Lugar vista')).dy,
      lessThan(tester.getTopLeft(find.text('Lugar bar')).dy),
    );

    await tocar(tester, find.text('Lugar bar'));
    expect(find.textContaining('Você já foi'), findsOneWidget);
    await tocar(tester, find.byTooltip('Fechar'));
    await tocar(tester, find.text('Remover').first);
    expect(visitados.guardados.map((v) => v.ponto.id), ['bar', 'clube']);

    await tocar(tester, find.text('Apagar histórico'));
    await tocar(tester, find.text('Cancelar'));
    expect(visitados.guardados, hasLength(2));
    await tocar(tester, find.text('Apagar histórico'));
    await tocar(tester, find.text('Apagar'));
    expect(visitados.guardados, isEmpty);
    expect(find.text('Nenhum lugar visitado ainda'), findsOneWidget);
  });

  testWidgets('sem conseguir ler, avisa e deixa tentar de novo', (
    tester,
  ) async {
    final visitados = VisitadosFalsos([visita(vista, 22)])
      ..falha = const FalhaVisitados('Não abriu.');
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      visitados: visitados,
    );
    await abrirHistorico(tester);
    expect(find.text('Não abriu.'), findsOneWidget);
    visitados.falha = null;
    await tocar(tester, find.text('Tentar de novo'));
    expect(find.text('Lugar vista'), findsOneWidget);
  });

  testWidgets('lugar visitado não é surpresa', (tester) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar, vista, comida]),
      visitados: VisitadosFalsos([visita(bar, 20)]),
    );
    await tocar(tester, find.byTooltip('Perguntar ao assistente'));
    await tocar(tester, find.widgetWithText(Atalho, 'Me surpreenda'));
    expect(find.widgetWithText(ItemLugar, 'Lugar vista'), findsOneWidget);
    expect(find.widgetWithText(ItemLugar, 'Lugar comida'), findsOneWidget);
    expect(find.widgetWithText(ItemLugar, 'Lugar bar'), findsNothing);
  });

  testWidgets('com "sugerir adultos" ligado, o adulto visitado aparece', (
    tester,
  ) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([bar]),
      preferencias: PreferenciasFalsas(const FiltroLugares(adultos: true)),
      visitados: VisitadosFalsos([visita(clube, 23)]),
    );
    await abrirHistorico(tester);
    expect(find.text('Lugar clube'), findsOneWidget);
  });

  testWidgets('cabe em tela pequena a 200%, em inglês e com o selo', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(
      tester,
      lingua: const Locale('en', 'US'),
      visitados: VisitadosFalsos([visita(vista, 22, ficticio: true)]),
    );
    await tocar(tester, find.byTooltip('Explore somewhere else'));
    await tocar(tester, find.text('Visited places'));
    expect(find.textContaining('Marked on Dec 22, 2026'), findsOneWidget);
    expect(find.byType(SeloDemonstracao), findsWidgets);
    esperarTextoInteiro(tester);
    await tocar(tester, find.text('Clear history'));
    esperarTextoInteiro(tester);
  });
}
