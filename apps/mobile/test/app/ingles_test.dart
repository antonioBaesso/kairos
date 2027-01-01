import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/regras_locais.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/mapa/data/cidades_embutidas.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/textos.dart';
import 'package:kairos/features/viagens/presentation/textos_viagem.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';
import 'package:material_ui/material_ui.dart';

import '../apoio/abrir_app.dart';
import '../apoio/assistente.dart';
import '../apoio/comentarios.dart';
import '../apoio/falsos.dart';
import '../apoio/viagens.dart';
import '../apoio/voz.dart';

const _ingles = Locale('en', 'US');

/// O que continua em português: nomes próprios.
final _nomes = RegExp(
  'Bar do Pátio|Casa Manjericão|Cine Aurora|Mirante da Vila|Subsolo|'
  'São Paulo|Rio de Janeiro|Consolação|Bela Vista|Al. Santos|Brasília|Florianópolis|Belém|'
  'Búzios|Goiânia|Cuiabá|Foz do Iguaçu|João Pessoa|Macapá|Maceió|Niterói',
);
final _portugues = RegExp(
  r'[ãõçáéíóúâêôà]|\b(para|lugar|lugares|com|em|hoje|aberto|fechado|viagem|'
  r'viagens|cidade|roteiro|agora|perto|de|da|que|um|uma|sem|seu|sua)\b',
  caseSensitive: false,
);

/// Todo texto na tela, inclusive o que só o leitor de tela lê.
void _esperarSoIngles(WidgetTester tester) {
  final textos = {
    for (final e in find.byType(RichText).evaluate())
      (e.widget as RichText).text.toPlainText(),
    for (final e in find.byType(Tooltip).evaluate())
      ?(e.widget as Tooltip).message,
    for (final e in find.byType(Semantics).evaluate())
      ?(e.widget as Semantics).properties.label,
  };
  expect(textos, isNotEmpty);
  expect(
    textos.where((t) => _portugues.hasMatch(t.replaceAll(_nomes, ''))),
    isEmpty,
  );
}

void main() {
  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    // Rolar sem precisar põe a foto do painel embaixo do botão de fechar
    if (alvo.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(alvo);
    }
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
    _esperarSoIngles(tester);
  }

  Future<void> voltarAoMapa(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      if (find.text('Explore').hitTestable().evaluate().isNotEmpty) return;
      final sair = [
        find.byTooltip('Close').hitTestable(),
        find.byTooltip('Back').hitTestable(),
      ].firstWhere((f) => f.evaluate().isNotEmpty);
      await tocar(tester, sair.last);
    }
    fail('não voltou ao mapa');
  }

  testWidgets('em inglês, nenhuma tela mostra português', (tester) async {
    await abrirApp(tester, lingua: _ingles);
    _esperarSoIngles(tester);
    await tocar(tester, find.text('Bar do Pátio'));
    expect(find.text('Directions'), findsOneWidget);
    await tocar(tester, find.text('Write a comment'));
    await tester.enterText(find.widgetWithText(TextField, 'Nickname'), 'Ana');
    await tester.enterText(find.widgetWithText(TextField, 'Comment'), 'Good');
    await tester.pumpAndSettle();
    await tocar(tester, find.byType(Checkbox));
    await tocar(tester, find.text('Publish'));
    await tocar(tester, find.text('Edit'));
    await tocar(tester, find.text('Cancel'));
    await tocar(tester, find.text('Delete'));
    await tocar(tester, find.text('Cancel'));
    await tocar(tester, find.byTooltip('Add to favorites'));
    await tocar(tester, find.text('Save to a trip'));
    await tocar(tester, find.text('New trip'));
    await tocar(tester, find.text('Save trip'));
    await voltarAoMapa(tester);
    await tocar(tester, find.byType(TextField));
    await tocar(tester, find.text('Favorites (1)'));
    await tocar(tester, find.text('Remove'));
    expect(find.text('No favorites yet'), findsOneWidget);
    await voltarAoMapa(tester);
    await tocar(tester, find.text('Explore'));
    await tocar(tester, find.text('My trips'));
    await voltarAoMapa(tester);
    await tocar(tester, find.byTooltip('Settings'));
    await tocar(tester, find.text('Assistant memory'));
    await voltarAoMapa(tester);
    await tocar(tester, find.byTooltip('Ask the assistant'));
    await tocar(tester, find.text('What can I do tonight?'));
    await tocar(tester, find.byTooltip('Plan an itinerary'));
    await tocar(tester, find.text('Plan an itinerary').last);
    await tocar(tester, find.text('Schedule for another day'));
    final agendar = find.widgetWithText(FilledButton, 'Schedule itinerary');
    await tocar(tester, agendar);
    await tocar(tester, find.text('Day'));
    await tocar(tester, find.text('29').last);
    await tocar(tester, find.text('OK'));
    await tocar(tester, find.text('Start time'));
    await tocar(tester, find.text('OK'));
    await tocar(tester, agendar);
    expect(find.textContaining('Calculated on Dec 27, 2026'), findsOneWidget);
    await tocar(tester, find.text('Delete itinerary'));
    await tocar(tester, find.text('Cancel'));
    await voltarAoMapa(tester);
    await tocar(tester, find.text('Explore'));
    await tocar(tester, find.text('My itineraries'));
    expect(find.text('December 2026'), findsOneWidget);
    await tocar(tester, find.byTooltip('Back'));
    await tocar(tester, find.text('Visited places'));
    expect(find.text('No visited places yet'), findsOneWidget);
  });

  testWidgets('em inglês, tudo inteiro em tela pequena com texto a 200%', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(tester, lingua: _ingles);
    esperarTextoInteiro(tester);
    for (final botao in ['Settings', 'Ask the assistant']) {
      await tocar(tester, find.byTooltip(botao));
      esperarTextoInteiro(tester);
      await tocar(tester, find.byTooltip('Back'));
    }
  });

  testWidgets('aparelho em outra língua vê inglês', (tester) async {
    await abrirApp(tester, lingua: const Locale('ja'));
    expect(find.text('Near you'), findsOneWidget);
  });

  testWidgets('trocar a língua do aparelho troca a tela aberta', (
    tester,
  ) async {
    await abrirApp(tester, lingua: _ingles);
    await tocar(tester, find.byTooltip('Settings'));
    tester.platformDispatcher.localesTestValue = const [Locale('pt', 'PT')];
    await tester.pumpAndSettle();
    expect(find.text('Lugares no mapa'), findsOneWidget);
    expect(find.text('Places on the map'), findsNothing);
  });

  testWidgets('a pergunta do roteiro também sai em inglês', (tester) async {
    final planejador = PlanejadorFalso()
      ..resposta = const Ok(Plano(texto: 'How do you get around?'));
    await abrirApp(
      tester,
      lingua: _ingles,
      demo: false,
      planejador: planejador,
    );
    await tocar(tester, find.byTooltip('Ask the assistant'));
    expect(find.textContaining('go to Groq'), findsOneWidget);
    await tocar(tester, find.text('I want to do something different today'));
    expect(find.textContaining('Made by artificial'), findsOneWidget);
  });

  testWidgets('comentários: denúncia, resto da lista e erros em inglês', (
    tester,
  ) async {
    final servidor = ComentariosFalsos([
      for (var i = 0; i < 3; i++)
        comentario('$i', apelido: 'Ann', texto: 'Nice place'),
      comentario(
        'meu',
        apelido: 'Ann',
        texto: 'Mine',
        meu: true,
        oculto: true,
        editadoEm: noiteDeDomingo,
      ),
    ])..porPagina = 2;
    await abrirApp(tester, lingua: _ingles, comentarios: servidor);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, find.text('Show more comments'));
    expect(find.text("You've seen all the comments."), findsOneWidget);
    await tocar(tester, find.text('Report').first);
    for (final motivo in MotivoSemComentario.values) {
      servidor.motivo = motivo;
      await tocar(tester, find.text('Something else'));
    }
    servidor.motivo = null;
    await tocar(tester, find.text('Something else'));
    expect(find.text('Reported. Thank you.'), findsOneWidget);
  });

  testWidgets('a pergunta sobre favoritos também sai em inglês', (
    tester,
  ) async {
    await abrirApp(tester, lingua: _ingles);
    await tocar(tester, find.text('Bar do Pátio'));
    await tocar(tester, find.byTooltip('Add to favorites'));
    await voltarAoMapa(tester);
    await tocar(tester, find.byTooltip('Ask the assistant'));
    await tocar(tester, find.text('Plan an itinerary'));
    await tocar(tester, find.text('Plan an itinerary').last);
    expect(find.textContaining('Want to use your favorites'), findsOneWidget);
    await tocar(tester, find.byTooltip('Cancel itinerary'));
    expect(find.textContaining("I didn't plan"), findsOneWidget);
  });

  testWidgets('a surpresa também sai em inglês', (tester) async {
    await abrirApp(tester, lingua: _ingles);
    await tocar(tester, find.byTooltip('Ask the assistant'));
    await tocar(tester, find.text('Surprise me'));
    expect(find.textContaining('A surprise up to'), findsOneWidget);
    while (find.text('Another surprise').evaluate().isNotEmpty) {
      await tocar(tester, find.text('Another surprise'));
    }
    expect(find.textContaining("I didn't find anything"), findsOneWidget);
  });

  testWidgets('a busca por voz também sai em inglês', (tester) async {
    final voz = VozFalsa(permitida: false);
    await abrirApp(tester, lingua: _ingles, voz: voz);
    await tocar(tester, find.byTooltip('Search by voice'));
    await tocar(tester, find.text('Continue'));
    expect(find.text('Speak now.'), findsOneWidget);
    expect(voz.ouviu, [(Idioma.ingles, UsoDaVoz.busca)]);
    for (final m in MotivoSemVoz.values) {
      voz.falhar(m);
      await tester.pumpAndSettle();
      _esperarSoIngles(tester);
      await tocar(tester, find.text('Try again'));
    }
  });

  testWidgets('o ditado no assistente também sai em inglês', (tester) async {
    final voz = VozFalsa();
    await abrirApp(tester, lingua: _ingles, voz: voz);
    await tocar(tester, find.byTooltip('Ask the assistant'));
    await tocar(tester, find.byTooltip('Dictate message'));
    expect(find.text('Dictate message'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);
    voz
      ..dizer(List.filled(200, 'bar').join(' '))
      ..terminar();
    await tester.pumpAndSettle();
    expect(find.text('Not everything fit.'), findsOneWidget);
  });

  group('regras em inglês', () {
    setUp(() => idiomaAtual = Idioma.ingles);
    tearDown(() => idiomaAtual = Idioma.portugues);

    test('distâncias, dias e datas', () {
      expect(distanciaCurta(1234), '1.2 km');
      expect(distanciaFalada(300), '300 metres away');
      final em = noiteDeDomingo.toUtc();
      expect(quandoComeca(em, em, 0), startsWith('today at '));
      expect(
        quandoComeca(em.add(const Duration(days: 2)), em, 0),
        startsWith('Tuesday at '),
      );
      expect(
        quandoComeca(em.add(const Duration(days: 9)), em, 0),
        matches(r'^[A-Z][a-z]{2} \d+ at '),
      );
      const dia = (ano: 2026, mes: 12, dia: 28);
      expect(diaEscrito(dia), 'Dec 28, 2026');
    });

    test('pedidos em inglês são entendidos', () {
      expect(ConsultaLugares.ler('bars open now')!.soAbertos, isTrue);
      expect(categoriasCitadas('a movie and then dinner'), {
        Categoria.cinema,
        Categoria.restaurante,
      });
      expect(falaDaNoite('What can I do tonight?'), isTrue);
      const p = PreferenciasRoteiro(
        horas: 6,
        km: 3,
        ritmo: Ritmo.tranquilo,
        tipos: {Categoria.bar, Categoria.cinema},
        aNoite: true,
      );
      expect(p.porEscrito, startsWith('6-hour itinerary tonight, relaxed'));
      final lido = PreferenciasRoteiro.ler(p.porEscrito)!;
      expect(
        (lido.horas, lido.km, lido.ritmo, lido.aNoite),
        (6, 3, Ritmo.tranquilo, true),
      );
      expect(lido.tipos, p.tipos);
    });

    test('cidades se acham pelo nome nas duas línguas', () {
      const cidades = CidadesEmbutidas();
      expect(cidades.buscar('lisbon').single.nomeCompleto, 'Lisbon, Portugal');
      expect(cidades.buscar('lisboa').single.nome, 'Lisbon');
    });

    test('lugar guardado longe do destino', () {
      const lugar = PontoInteresse(
        id: 'x',
        nome: 'Pub',
        categoria: Categoria.bar,
        local: Coordenada(0, 0),
      );
      final viagem = criarViagem('v');
      expect(
        viagem.centroPara((ponto: lugar, ficticio: false)).nomeCompleto,
        'Pub, saved place',
      );
    });

    test('modo básico responde em inglês', () {
      expect(const RegrasLocais(), isNotNull);
      expect(Categoria.turismo.nome, 'Attraction');
      expect(Transporte.publico.nome, 'Public transport');
    });
  });
}
