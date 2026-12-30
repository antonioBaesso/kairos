import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/detalhes.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/bolhas/bolha_lugar.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';

final _pagina = Uri.parse('https://pt.wikipedia.org/wiki/Teatro');

PontoInteresse _lugar(
  String nome,
  double metros, {
  List<String> temas = const [],
  Detalhes detalhes = const Detalhes(),
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: Categoria.turismo,
  local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
  temas: temas,
  detalhes: detalhes,
);

void main() {
  Map<String, bool> destaques(WidgetTester tester) => {
    for (final b in tester.widgetList<BolhaLugar>(find.byType(BolhaLugar)))
      b.lugar.id: b.destaque,
  };

  group('borda de destaque', () {
    final lugares = [
      _lugar('Teatro', 900, temas: ['teatro']),
      _lugar('Mirante', -900, temas: ['mirante']),
    ];

    testWidgets('só nos lugares que combinam com a memória', (tester) async {
      final leitor = tester.ensureSemantics();
      await abrirApp(
        tester,
        lugares: LugaresFalsos(lugares),
        memoria: MemoriaFalsa(const Memoria(gostos: ['gosta de teatro'])),
      );
      expect(destaques(tester), {'Teatro': true, 'Mirante': false});
      expect(
        find.bySemanticsLabel(RegExp('^Teatro.*combina com seu gosto')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('^Mirante.*combina com seu gosto')),
        findsNothing,
      );
      leitor.dispose();
    });

    testWidgets('em nenhum, se nada se sabe da pessoa', (tester) async {
      await abrirApp(tester, lugares: LugaresFalsos(lugares));
      expect(destaques(tester), {'Teatro': false, 'Mirante': false});
    });
  });

  testWidgets('o painel mostra o resumo, a origem e os contatos', (
    tester,
  ) async {
    final navegador = NavegadorFalso();
    await abrirApp(
      tester,
      navegador: navegador,
      lugares: LugaresFalsos([
        _lugar(
          'Teatro',
          900,
          detalhes: Detalhes(
            resumo: (texto: 'Teatro aberto em 1911.', pagina: _pagina),
            telefone: '+55 (11) 5555-0100',
            instagram: 'teatro.sp',
            comodidades: const [Comodidade.acessivel, Comodidade.wifi],
          ),
        ),
      ]),
    );
    await tester.tap(find.text('Teatro'));
    await tester.pumpAndSettle();
    expect(find.text('Teatro aberto em 1911.'), findsOneWidget);
    expect(find.text('Acessível a cadeirantes'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    for (final texto in [
      'Wikipédia · CC BY-SA 4.0',
      '+55 (11) 5555-0100',
      '@teatro.sp',
    ]) {
      await tester.ensureVisible(find.text(texto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(texto));
      await tester.pumpAndSettle();
    }
    expect(navegador.pedidos, [
      _pagina,
      Uri.parse('tel:+551155550100'),
      Uri.parse('https://www.instagram.com/teatro.sp/'),
    ]);
  });

  testWidgets('sem detalhes, o painel não mostra linha vazia', (tester) async {
    await abrirApp(tester, lugares: LugaresFalsos([_lugar('Teatro', 900)]));
    await tester.tap(find.text('Teatro'));
    await tester.pumpAndSettle();
    expect(find.text('Teatro'), findsWidgets);
    for (final texto in ['Telefone', 'Instagram', 'Wikipédia']) {
      expect(find.textContaining(texto), findsNothing, reason: texto);
    }
  });
}
