import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/navegador.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/viagens/data/viagens_no_aparelho.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/viagens.dart';

final _pagina = Uri.parse('https://commons.wikimedia.org/wiki/File:Museu.jpg');

final _site = Uri.parse('https://www.museu.org.br/visita');

PontoInteresse _museu({String? autor = 'Ana Souza'}) => PontoInteresse(
  id: 'm',
  nome: 'Museu',
  categoria: Categoria.turismo,
  local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
  foto: Uri.parse('demo:praia'),
  creditoFoto: CreditoFoto(
    autor: autor,
    licenca: 'CC BY-SA 4.0',
    pagina: _pagina,
  ),
  site: _site,
);

void main() {
  const credito = 'Foto: Ana Souza · CC BY-SA 4.0 · Wikimedia Commons';

  testWidgets('o painel credita a foto e abre a página dela', (tester) async {
    final navegador = NavegadorFalso();
    await abrirApp(
      tester,
      lugares: LugaresFalsos([_museu()]),
      navegador: navegador,
    );
    await tester.tap(find.text('Museu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(credito));
    await tester.pumpAndSettle();
    expect(navegador.pedidos, [_pagina]);
    expect(find.textContaining('abrir a página'), findsNothing);

    navegador.resposta = const Erro(FalhaPagina());
    await tester.tap(find.text(credito));
    await tester.pumpAndSettle();
    expect(find.textContaining('abrir a página'), findsOneWidget);
  });

  testWidgets('leva às avaliações do lugar, se ele existe de verdade', (
    tester,
  ) async {
    final navegador = NavegadorFalso();
    await abrirApp(
      tester,
      lugares: LugaresFalsos([_museu()]),
      navegador: navegador,
    );
    await tester.tap(find.text('Museu'));
    await tester.pumpAndSettle();
    final link = find.text('Ver avaliações no Google Maps');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    final pagina = navegador.pedidos.single;
    expect(pagina.host, 'www.google.com');
    expect(pagina.queryParameters['query'], startsWith('Museu, -23.'));
  });

  testWidgets('foto sem autor diz isso; sem crédito, não há linha', (
    tester,
  ) async {
    await abrirApp(tester, lugares: LugaresFalsos([_museu(autor: null)]));
    await tester.tap(find.text('Museu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('autor não informado'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await abrirApp(tester);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Foto:'), findsNothing);
    expect(find.text('Site'), findsNothing);
  });

  testWidgets('foto do site oficial é creditada ao site', (tester) async {
    const licenca = 'Site oficial';
    final lugar = PontoInteresse(
      id: 'm',
      nome: 'Museu',
      categoria: Categoria.turismo,
      local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
      foto: Uri.parse('demo:praia'),
      creditoFoto: CreditoFoto(
        autor: 'museu.org.br',
        licenca: licenca,
        pagina: _site,
      ),
    );
    await abrirApp(tester, lugares: LugaresFalsos([lugar]));
    await tester.tap(find.text('Museu'));
    await tester.pumpAndSettle();
    expect(find.text('Foto: museu.org.br · $licenca'), findsOneWidget);
  });

  testWidgets('o site do lugar aparece no painel e abre no navegador', (
    tester,
  ) async {
    final navegador = NavegadorFalso()..resposta = const Erro(FalhaPagina());
    await abrirApp(
      tester,
      lugares: LugaresFalsos([_museu()]),
      navegador: navegador,
    );
    await tester.tap(find.text('Museu'));
    await tester.pumpAndSettle();
    final site = find.text('museu.org.br');
    await tester.ensureVisible(site);
    await tester.tap(site);
    await tester.pumpAndSettle();
    expect(navegador.pedidos, [_site]);
    // A falha aparece uma vez, junto do link tocado
    expect(find.textContaining('abrir a página'), findsOneWidget);
  });

  testWidgets('crédito inteiro em tela pequena com texto a 200%', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    final museu = _museu();
    await abrirApp(tester, lugares: LugaresFalsos([museu]));
    abrirPainel(tester.element(find.byType(Scaffold).first), museu);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    esperarTextoInteiro(tester);
    expect(find.text(credito), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(TextButton, credito)).height,
      greaterThanOrEqualTo(48),
    );
  });

  test('crédito e site continuam com o lugar guardado numa viagem', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final viagem = criarViagem('v')
        .comLugar((ponto: _museu(), ficticio: false));
    await ViagensNoAparelho(SharedPreferencesAsync()).gravar([viagem]);

    final lidas = await ViagensNoAparelho(SharedPreferencesAsync()).ler();
    expect((lidas as Ok).valor, [viagem]);
    final guardado = viagem.lugares.single.ponto;
    expect(guardado.creditoFoto?.autor, 'Ana Souza');
    expect(guardado.site, _site);
  });
}
