import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/preferencias.dart';

const _sushi = PontoInteresse(
  id: 'osm-1',
  nome: 'Hakka Sushi',
  categoria: Categoria.restaurante,
  local: ondeEstou,
  fusoMinutos: -180,
);

/// noiteDeDomingo mais [horas].
DateTime _em(int horas, [int minutos = 0]) =>
    noiteDeDomingo.toUtc().add(Duration(hours: horas, minutes: minutos));

final _roteiro = Plano(
  texto: 'Uma noite de sushi.',
  paradas: [
    ParadaDoPlano(
      lugar: _sushi,
      chegada: _em(2),
      saida: _em(3),
      motivo: 'Você gosta de sushi.',
      trajeto: Trajeto(
        modo: Transporte.publico,
        saida: _em(1, 41),
        chegada: _em(2),
        linhas: ['Ônibus 609F-10', 'METRÔ L2'],
      ),
    ),
  ],
  aprendidos: [
    (texto: 'gosta de sushi', sensivel: false),
    (texto: 'gosta de festas LGBT', sensivel: true),
  ],
);

void main() {
  late PlanejadorFalso planejador;
  late MemoriaFalsa memoria;
  setUp(() {
    planejador = PlanejadorFalso();
    memoria = MemoriaFalsa();
  });

  Future<void> abrir(WidgetTester tester, {bool adultos = false}) async {
    await abrirApp(
      tester,
      demo: false,
      planejador: planejador,
      memoria: memoria,
      preferencias: PreferenciasFalsas(FiltroLugares(adultos: adultos)),
    );
    await tester.tap(find.byTooltip('Perguntar ao assistente'));
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> dizer(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
  }

  testWidgets('avisa para onde vai o que a pessoa escreve', (tester) async {
    await abrir(tester);
    expect(find.textContaining('vão para a Groq'), findsOneWidget);
  });

  testWidgets('roteiro com horários, linhas, volta e lugar para abrir', (
    tester,
  ) async {
    planejador.resposta = Ok(_roteiro);
    await abrir(tester);
    await tocar(tester, find.text('Hoje quero fazer algo diferente'));
    expect(
      find.textContaining('de transporte público, 19 min'),
      findsOneWidget,
    );
    expect(find.textContaining('Ônibus 609F-10 → METRÔ L2'), findsOneWidget);
    expect(find.textContaining('1. hoje às'), findsOneWidget);
    expect(find.textContaining('não achei como voltar'), findsOneWidget);
    await tocar(tester, find.text('Hakka Sushi'));
    expect(find.text('Como chegar'), findsOneWidget);
  });

  testWidgets('guarda o gosto comum; o sensível, só com o sim', (tester) async {
    planejador.resposta = Ok(_roteiro);
    await abrir(tester);
    await dizer(tester, 'curto sushi e festa lgbt');
    expect(memoria.guardada.gostos, ['gosta de sushi']);
    expect(find.textContaining('Vou lembrar: gosta de sushi'), findsOneWidget);
    await tocar(tester, find.text('Lembrar'));
    expect(memoria.guardada.gostos, ['gosta de sushi', 'gosta de festas LGBT']);
    expect(find.textContaining('Guardado só neste aparelho'), findsOneWidget);
  });

  testWidgets('a pergunta tem opções, e a resposta leva a conversa', (
    tester,
  ) async {
    memoria = MemoriaFalsa(const Memoria(gostos: ['curte trilha']));
    planejador.resposta = const Ok(
      Plano(texto: 'Como você vai?', opcoes: ['Carro', 'A pé']),
    );
    await abrir(tester, adultos: true);
    await dizer(tester, 'algo diferente');
    planejador.resposta = Ok(_roteiro);
    await tocar(tester, find.text('Carro'));
    expect(find.widgetWithText(FilledButton, 'A pé'), findsNothing);
    var pedido = planejador.pedidos.last;
    expect(pedido.mensagem, 'Carro');
    expect(pedido.memoria.gostos, ['curte trilha']);
    expect(pedido.adultos, isTrue);
    expect(pedido.temRoteiro, isFalse);
    expect(pedido.conversa, [
      (daPessoa: true, texto: 'algo diferente'),
      (daPessoa: false, texto: 'Como você vai?'),
    ]);
    await dizer(tester, 'troca o jantar');
    pedido = planejador.pedidos.last;
    expect(pedido.temRoteiro, isTrue);
    expect(pedido.conversa.last.texto, contains('Hakka Sushi'));
  });

  testWidgets('sem inteligência artificial, valem as regras do app', (
    tester,
  ) async {
    await abrir(tester);
    await dizer(tester, 'roteiro de 4 horas');
    expect(find.textContaining('sem inteligência artificial'), findsOneWidget);
    planejador.resposta = const Erro(FalhaAssistente('caiu'));
    await dizer(tester, 'oi');
    expect(find.text('caiu'), findsOneWidget);
  });

  testWidgets('a pessoa vê, muda e apaga a memória', (tester) async {
    memoria = MemoriaFalsa(
      const Memoria(gostos: ['gosta de sushi', 'curte trilha']),
    );
    await abrirApp(tester, memoria: memoria);
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Memória do assistente'));
    await tocar(tester, find.text('Carro'));
    expect(memoria.guardada.transporte, Transporte.carro);
    await tocar(tester, find.byTooltip('Apagar: gosta de sushi'));
    expect(memoria.guardada.gostos, ['curte trilha']);

    memoria.falhar = true;
    await tocar(tester, find.text('Apagar tudo'));
    expect(find.textContaining('Não foi possível guardar'), findsOneWidget);
    expect(find.text('curte trilha'), findsOneWidget);
    memoria.falhar = false;
    await tocar(tester, find.text('Apagar tudo'));
    expect(memoria.guardada.vazia, isTrue);
    expect(find.textContaining('Nada ainda'), findsOneWidget);
  });

  testWidgets('tudo inteiro em tela pequena com texto a 200%', (tester) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    planejador.resposta = Ok(_roteiro);
    await abrir(tester);
    await tocar(tester, find.text('Hoje quero fazer algo diferente'));
    esperarTextoInteiro(tester);
  });
}
