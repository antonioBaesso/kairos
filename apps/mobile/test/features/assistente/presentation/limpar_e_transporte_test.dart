import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/atalho.dart';
import 'package:kairos/core/widgets/linha_escolha.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/tema.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/favoritos.dart';
import '../../../apoio/roteiros.dart';
import '../../../apoio/viagens.dart';

void main() {
  final limpar = find.byTooltip('Limpar conversa');
  final pergunta = find.textContaining('Como você se desloca em');

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> conversar(WidgetTester tester) =>
      tocar(tester, find.byTooltip('Perguntar ao assistente'));

  Future<void> dizer(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.pump();
    await tocar(tester, find.byTooltip('Enviar'));
  }

  Future<void> irPara(WidgetTester tester, String cidade) async {
    await tocar(tester, find.byTooltip('Explorar outro lugar'));
    await tester.enterText(find.byType(TextField), cidade);
    await tester.pumpAndSettle();
    await tocar(tester, find.text(cidade).last);
  }

  testWidgets('limpar apaga a conversa e o que foi dito nela', (tester) async {
    final memoria = MemoriaFalsa(
      const Memoria(
        gostos: ['gosta de teatro'],
        transporte: Transporte.carro,
        escolhas: {Tema.bar: 1},
      ),
    );
    final comida = lugarAberto('comida', Categoria.restaurante);
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([comida]),
      memoria: memoria,
    );
    await conversar(tester);
    expect(limpar, findsNothing);
    await dizer(tester, 'adoro museu');
    await dizer(tester, 'tem um bar por aqui?');
    await dizer(tester, 'me surpreenda sem restaurante');
    expect(memoria.guardada.gostos, ['gosta de teatro', 'gosta de museus']);
    expect(memoria.guardada.escolhas[Tema.bar], 3);

    await tocar(tester, limpar);
    await tocar(tester, find.text('Cancelar'));
    expect(find.text('adoro museu'), findsOneWidget);

    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(find.text('adoro museu'), findsNothing);
    expect(find.text('Bora fazer o quê?'), findsOneWidget);
    expect(limpar, findsNothing);
    // O que já estava na memória fica
    expect(memoria.guardada.gostos, ['gosta de teatro']);
    expect(memoria.guardada.escolhas, {Tema.bar: 1});
    expect(memoria.guardada.transporte, Transporte.carro);

    // A recusa foi esquecida
    await tocar(tester, find.widgetWithText(Atalho, 'Me surpreenda'));
    expect(find.widgetWithText(ItemLugar, 'Lugar comida'), findsOneWidget);

    // E o lugar já sugerido pode voltar
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    await tocar(tester, find.widgetWithText(Atalho, 'Me surpreenda'));
    expect(find.widgetWithText(ItemLugar, 'Lugar comida'), findsOneWidget);
  });

  testWidgets('sem conseguir apagar da memória, avisa e mantém a conversa', (
    tester,
  ) async {
    final memoria = MemoriaFalsa();
    await abrirApp(tester, memoria: memoria);
    await conversar(tester);
    await dizer(tester, 'adoro museu');
    memoria.falhar = true;
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(find.text(FalhaMemoria().mensagem), findsOneWidget);
    expect(find.text('adoro museu'), findsOneWidget);
    memoria.falhar = false;
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(find.text(FalhaMemoria().mensagem), findsNothing);
    expect(memoria.guardada.gostos, isEmpty);
  });

  testWidgets('limpar desfaz as escolhas do roteiro', (tester) async {
    await abrirApp(tester);
    await conversar(tester);
    await tocar(tester, find.text('Montar roteiro'));
    final cinema = find.widgetWithText(ChoiceChip, 'Cinema');
    bool marcado() => tester.widget<ChoiceChip>(cinema).selected;
    final antes = marcado();
    await tocar(tester, cinema);
    expect(marcado(), !antes);
    await tocar(tester, find.text('Montar roteiro').last);
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    await tocar(tester, find.text('Montar roteiro'));
    expect(marcado(), antes);
  });

  testWidgets('ao trocar de cidade pergunta o transporte, uma vez em cada', (
    tester,
  ) async {
    final memoria = MemoriaFalsa(const Memoria(transporte: Transporte.carro));
    final planejador = PlanejadorFalso();
    await abrirApp(tester, memoria: memoria, planejador: planejador);
    await conversar(tester);
    expect(pergunta, findsNothing);
    await dizer(tester, 'um bar');
    expect(planejador.pedidos.last.memoria.transporte, Transporte.carro);
    await tocar(tester, find.byTooltip('Voltar'));

    await irPara(tester, 'Rio de Janeiro');
    await conversar(tester);
    expect(
      find.text('Como você se desloca em Rio de Janeiro?'),
      findsOneWidget,
    );
    // Sem resposta, o servidor fica sabendo que falta perguntar
    await dizer(tester, 'um bar');
    expect(planejador.pedidos.last.memoria.transporte, isNull);
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    await tocar(tester, find.text('Transporte público'));
    expect(pergunta, findsNothing);
    expect(memoria.guardada.transportes, {
      'Rio de Janeiro': Transporte.publico,
    });
    expect(memoria.guardada.transporte, Transporte.carro);
    await dizer(tester, 'um bar');
    expect(planejador.pedidos.last.memoria.transporte, Transporte.publico);
    await tocar(tester, find.byTooltip('Voltar'));

    await irPara(tester, 'Curitiba');
    await conversar(tester);
    expect(find.text('Como você se desloca em Curitiba?'), findsOneWidget);
    await tocar(tester, find.byTooltip('Voltar'));
    await irPara(tester, 'Rio de Janeiro');
    await conversar(tester);
    expect(pergunta, findsNothing);
  });

  testWidgets('a opção desligada usa o mesmo em toda parte', (tester) async {
    final memoria = MemoriaFalsa(const Memoria(transporte: Transporte.carro));
    final planejador = PlanejadorFalso();
    await abrirApp(tester, memoria: memoria, planejador: planejador);
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(
      tester,
      find.widgetWithText(LinhaEscolha, 'Lembrar o transporte de cada cidade'),
    );
    expect(memoria.guardada.transportePorCidade, isFalse);
    await tocar(tester, find.byTooltip('Voltar'));
    await irPara(tester, 'Rio de Janeiro');
    await conversar(tester);
    expect(pergunta, findsNothing);
    await dizer(tester, 'um bar');
    expect(planejador.pedidos.last.memoria.transporte, Transporte.carro);
  });

  testWidgets('favorito visto no mapa pergunta pela cidade, não pelo lugar', (
    tester,
  ) async {
    await abrirApp(
      tester,
      favoritos: FavoritosFalsos([Favorito(enseada, ficticio: true)]),
    );
    await tocar(tester, find.byType(TextField));
    await tocar(tester, find.text('Favoritos (1)'));
    await tocar(tester, find.text('Ver no mapa'));
    await tocar(tester, find.byTooltip('Fechar'));
    await conversar(tester);
    expect(
      find.text('Como você se desloca em Rio de Janeiro?'),
      findsOneWidget,
    );
  });

  testWidgets('a memória mostra e apaga o de cada cidade', (tester) async {
    final memoria = MemoriaFalsa(
      const Memoria(transportes: {'Curitiba': Transporte.aPe}),
    );
    await abrirApp(tester, memoria: memoria);
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Memória do assistente'));
    expect(find.text('Curitiba: A pé'), findsOneWidget);
    await tocar(tester, find.byTooltip('Apagar: transporte em Curitiba'));
    expect(memoria.guardada.transportes, isEmpty);
  });

  testWidgets('em inglês e a 200%, pergunta e confirmação cabem', (
    tester,
  ) async {
    usarTela(tester, const Size(320, 568), texto: 2);
    await abrirApp(tester, lingua: const Locale('en', 'US'));
    await tocar(tester, find.byTooltip('Explore somewhere else'));
    await tester.enterText(find.byType(TextField), 'Curitiba');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Curitiba').last);
    await tocar(tester, find.byTooltip('Ask the assistant'));
    expect(find.text('How do you get around in Curitiba?'), findsOneWidget);
    esperarTextoInteiro(tester);
    await tocar(tester, find.byTooltip('Surprise me'));
    await tocar(tester, find.byTooltip('Clear chat'));
    esperarTextoInteiro(tester);
    await tocar(tester, find.text('Clear'));
    expect(find.text('How do you get around in Curitiba?'), findsOneWidget);
  });

  testWidgets('limpar devolve o antigo que a conversa descartou', (
    tester,
  ) async {
    // Aprender no limite descarta o gosto mais velho e corta os pontos
    final antes = Memoria(
      gostos: [for (var i = 0; i < Memoria.maximoDeGostos; i++) 'gosto $i'],
      escolhas: const {Tema.teatro: 56, Tema.bar: 2, Tema.museu: 1},
    );
    final memoria = MemoriaFalsa(antes);
    await abrirApp(tester, memoria: memoria);
    await conversar(tester);
    await dizer(tester, 'tem um bar por aqui?');
    await dizer(tester, 'adoro museu');
    expect(memoria.guardada.gostos, isNot(contains('gosto 0')));
    expect(memoria.guardada.escolhas[Tema.teatro], 28);
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(memoria.guardada.gostos, antes.gostos);
    expect(memoria.guardada.escolhas, antes.escolhas);
  });

  testWidgets('limpar apaga também o dado pessoal lembrado na conversa', (
    tester,
  ) async {
    final memoria = MemoriaFalsa();
    final planejador = PlanejadorFalso()
      ..resposta = const Ok(
        Plano(
          texto: 'Entendi.',
          aprendidos: [(texto: 'é católica', sensivel: true)],
        ),
      );
    await abrirApp(tester, memoria: memoria, planejador: planejador);
    await conversar(tester);
    await dizer(tester, 'sou católica');
    await tocar(tester, find.text('Lembrar'));
    expect(memoria.guardada.gostos, ['é católica']);
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(memoria.guardada.gostos, isEmpty);
  });

  testWidgets('lugar longe de toda cidade não muda o transporte de casa', (
    tester,
  ) async {
    final memoria = MemoriaFalsa(const Memoria(transporte: Transporte.carro));
    await abrirApp(
      tester,
      memoria: memoria,
      favoritos: FavoritosFalsos([
        Favorito(
          const PontoInteresse(
            id: 'ilha',
            nome: 'Bar da Ilha',
            categoria: Categoria.bar,
            local: Coordenada(-20, -30),
          ),
          ficticio: true,
        ),
      ]),
    );
    await tocar(tester, find.byType(TextField));
    await tocar(tester, find.text('Favoritos (1)'));
    await tocar(tester, find.text('Ver no mapa'));
    await tocar(tester, find.byTooltip('Fechar'));
    await conversar(tester);
    expect(pergunta, findsOneWidget);
    await tocar(tester, find.text('A pé'));
    expect(memoria.guardada.transporte, Transporte.carro);
    // O nome do lugar não fica guardado
    expect(memoria.guardada.transportes, {'outros lugares': Transporte.aPe});
  });

  testWidgets('desligada e sem transporte, não pergunta pela cidade', (
    tester,
  ) async {
    await abrirApp(
      tester,
      memoria: MemoriaFalsa(const Memoria(transportePorCidade: false)),
    );
    await irPara(tester, 'Curitiba');
    await conversar(tester);
    expect(pergunta, findsNothing);
  });

  testWidgets('sem nada aprendido, limpar não depende de gravar', (
    tester,
  ) async {
    final memoria = MemoriaFalsa()..falhar = true;
    await abrirApp(tester, memoria: memoria);
    await conversar(tester);
    await dizer(tester, 'oi');
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(find.text('oi'), findsNothing);
    expect(find.text(FalhaMemoria().mensagem), findsNothing);
  });

  testWidgets('o que muda na Memória no meio da conversa sobrevive', (
    tester,
  ) async {
    final memoria = MemoriaFalsa(
      const Memoria(gostos: ['gosta de teatro', 'gosta de sushi']),
    );
    await abrirApp(tester, memoria: memoria);
    await conversar(tester);
    await dizer(tester, 'adoro museu');
    await tocar(tester, find.byTooltip('Voltar'));
    await tocar(tester, find.byTooltip('Configurações'));
    await tocar(tester, find.text('Memória do assistente'));
    await tocar(tester, find.byTooltip('Apagar: gosta de teatro'));
    await tocar(tester, find.text('Carro'));
    await tocar(tester, find.byTooltip('Voltar'));
    await tocar(tester, find.byTooltip('Voltar'));
    await conversar(tester);
    await tocar(tester, limpar);
    await tocar(tester, find.text('Limpar'));
    expect(memoria.guardada.gostos, ['gosta de sushi']);
    expect(memoria.guardada.transporte, Transporte.carro);
  });
}
