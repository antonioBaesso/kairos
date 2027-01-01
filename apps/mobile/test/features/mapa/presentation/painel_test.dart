import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/widgets/encolhe_ao_tocar.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/lugares_proximos.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/rotas_externas.dart';
import 'package:kairos/features/mapa/presentation/painel/lista_lugares.dart';
import 'package:kairos/features/mapa/presentation/painel/painel_lugar.dart';
import 'package:kairos/features/mapa/presentation/textos.dart';
import 'package:kairos/features/mapa/presentation/widgets/foto_lugar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../apoio/abrir_app.dart';
import '../../../apoio/falsos.dart';

void main() {
  testWidgets('evento de fora: hora do lugar, sem inventar fim ou descrição', (
    tester,
  ) async {
    final teatro = PontoInteresse(
      id: 't',
      nome: 'Teatro de Manaus',
      categoria: Categoria.turismo,
      local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
      fusoMinutos: -240,
      programacao: [
        Programacao(
          titulo: 'Ópera',
          descricao: '',
          inicio: noiteDeDomingo.add(const Duration(hours: 2)),
        ),
      ],
    );
    await abrirApp(tester, lugares: LugaresFalsos([teatro]));
    await tester.tap(find.text('Teatro de Manaus'));
    await tester.pumpAndSettle();
    final hora = noiteDeDomingo.toUtc().subtract(const Duration(hours: 2)).hour;
    expect(find.text('Começa hoje às $hora:30'), findsOneWidget);
    expect(find.text('Horário não informado'), findsWidgets);
    expect(
      find.descendant(of: find.byType(PainelLugar), matching: find.text('')),
      findsNothing,
    );
  });

  final painel = find.byType(PainelLugar);
  Finder noPainel(String texto) =>
      find.descendant(of: painel, matching: find.textContaining(texto));

  testWidgets('tocar na bolha abre o painel com todos os campos', (
    tester,
  ) async {
    await abrirApp(tester);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: painel, matching: find.byType(FotoLugar)),
      findsOneWidget,
    );
    for (final texto in [
      'Bar do Pátio',
      'A 160 m',
      'Aberto até 0:00',
      '17:00 às 0:00',
      'Al. Santos',
      'O que fazer agora',
      'Jazz no pátio',
      'Agora, até 22:00',
      'Trio ao vivo',
      'Atualizado às',
    ]) {
      expect(noPainel(texto), findsOneWidget, reason: texto);
    }
    // O do lugar e o dos comentários
    expect(noPainel('Demonstração'), findsNWidgets(2));
    expect(
      find.descendant(of: painel, matching: find.text('Bar')),
      findsOneWidget,
    );
    expect(find.text('Como chegar'), findsOneWidget);

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(painel, findsNothing);
  });

  testWidgets('com o painel aberto, a troca de tema muda fundo e texto', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await abrirApp(tester);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    Color fundo() => tester
        .widget<Material>(
          find.ancestor(of: painel, matching: find.byType(Material)).first,
        )
        .color!;
    final claro = fundo();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(fundo().computeLuminance(), lessThan(claro.computeLuminance() / 4));
  });

  testWidgets('com a lista aberta, a troca de tema muda fundo e título', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    usarTela(tester, const Size(320, 568));
    await abrirApp(tester);
    await tester.tap(find.textContaining(RegExp(r'^\+\d+$')));
    await tester.pumpAndSettle();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    final titulo = tester.widget<Text>(find.text('Mais lugares por aqui'));
    expect(titulo.style!.color!.computeLuminance(), greaterThan(0.6));
  });

  testWidgets('sem dados, diz o que não foi informado', (tester) async {
    await abrirApp(
      tester,
      demo: false,
      lugares: LugaresFalsos([
        PontoInteresse(
          id: 'x',
          nome: 'Lugar X',
          categoria: Categoria.turismo,
          local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
        ),
      ]),
    );
    await tester.tap(find.text('Lugar X'));
    await tester.pumpAndSettle();
    expect(noPainel('Sem programação informada'), findsOneWidget);
    expect(noPainel('Horário não informado'), findsOneWidget);
    expect(noPainel('Endereço não informado'), findsOneWidget);
    expect(noPainel('Demonstração'), findsNothing);
  });

  testWidgets('o que ainda vai começar aparece com a hora', (tester) async {
    await abrirApp(tester);
    await tester.tap(find.text('Cine Aurora'));
    await tester.pumpAndSettle();
    expect(noPainel('Começa hoje às 21:00'), findsOneWidget);
    expect(noPainel('Agora, até'), findsNothing);
  });

  testWidgets('evento de vários dias mostra a data em que termina', (
    tester,
  ) async {
    final lugar = PontoInteresse(
      id: 'x',
      nome: 'Lugar X',
      categoria: Categoria.turismo,
      local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
      horario: const Horario(fusoMinutos: -180, periodos: []),
      programacao: [
        Programacao(
          titulo: 'Exposição',
          descricao: '',
          inicio: noiteDeDomingo.subtract(const Duration(days: 1)),
          fim: noiteDeDomingo.add(const Duration(days: 20)),
        ),
      ],
    );
    await abrirApp(tester, lugares: LugaresFalsos([lugar]));
    await tester.tap(find.text('Lugar X'));
    await tester.pumpAndSettle();
    expect(noPainel('Agora, até 16/01 às 20:30'), findsOneWidget);
  });

  testWidgets('aberto, o painel acompanha os dados novos do lugar', (
    tester,
  ) async {
    PontoInteresse lugar(String endereco) => PontoInteresse(
      id: 'x',
      nome: 'Lugar X',
      categoria: Categoria.bar,
      local: Coordenada(ondeEstou.lat + 0.005, ondeEstou.lng),
      endereco: endereco,
    );
    final lugares = LugaresFalsos([lugar('Rua Velha')]);
    await abrirApp(tester, lugares: lugares);
    await tester.tap(find.text('Lugar X'));
    await tester.pumpAndSettle();
    expect(noPainel('Rua Velha'), findsOneWidget);

    Future<void> chegou(int minutos, {bool saiu = false}) async {
      lugares.emitir(
        LugaresMudaram(
          alterados: [if (!saiu) lugar('Rua Nova')],
          removidos: {if (saiu) 'x'},
          atualizadoEm: noiteDeDomingo.add(Duration(minutes: minutos)),
        ),
      );
      await tester.pumpAndSettle();
    }

    final hora = horaEscrita(noiteDeDomingo.add(const Duration(minutes: 5)));
    await chegou(5);
    expect(noPainel('Rua Nova'), findsOneWidget);
    expect(noPainel('Atualizado às $hora'), findsOneWidget);

    // Saiu da lista: ficam os últimos dados, com a hora deles
    await chegou(9, saiu: true);
    expect(noPainel('Rua Nova'), findsOneWidget);
    expect(noPainel('Atualizado às $hora'), findsOneWidget);
  });

  testWidgets('"Como chegar" abre o app de mapas; a falha vira mensagem', (
    tester,
  ) async {
    final mapas = AppDeMapasFalso();
    await abrirApp(tester, mapas: mapas);
    await tester.tap(find.text('Bar do Pátio'));
    await tester.pumpAndSettle();
    const mensagem = 'Não foi possível abrir o app de mapas neste aparelho.';

    await tester.tap(find.text('Como chegar'));
    await tester.pumpAndSettle();
    expect(mapas.pedidos, ['demo-bar-do-patio']);
    expect(find.text(mensagem), findsNothing);

    // Toque duplo: um pedido só
    mapas
      ..resposta = Erro(FalhaRota())
      ..espera = Completer<void>();
    await tester.tap(find.text('Como chegar'));
    await tester.tap(find.text('Como chegar'));
    mapas.espera!.complete();
    await tester.pumpAndSettle();
    expect(mapas.pedidos, hasLength(2));
    expect(find.text(mensagem), findsOneWidget);

    mapas.resposta = const Ok(null);
    await tester.tap(find.text('Como chegar'));
    await tester.pumpAndSettle();
    expect(find.text(mensagem), findsNothing);
  });

  testWidgets('tocar no grupo lista os lugares, e cada um abre o painel', (
    tester,
  ) async {
    final leitor = tester.ensureSemantics();
    usarTela(tester, const Size(360, 640));
    final lugares = [
      for (var i = 0; i < 12; i++)
        PontoInteresse(
          id: '$i',
          nome: 'Lugar $i',
          categoria: Categoria.bar,
          local: Coordenada(ondeEstou.lat + 0.004, ondeEstou.lng + i * 1e-5),
        ),
    ];
    await abrirApp(tester, lugares: LugaresFalsos(lugares));
    await tester.tap(find.textContaining(RegExp(r'^\+\d+$')));
    await tester.pumpAndSettle();
    expect(find.text('Mais lugares por aqui'), findsOneWidget);

    expect(
      tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Lugar .*, bar, a 4[0-9]0 metros')).first,
      ),
      isSemantics(isButton: true, hasTapAction: true),
    );
    // Com a lista rolada, o botão de fechar não cobre os itens
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final fechar = tester.getRect(find.byTooltip('Fechar'));
    expect(
      fechar.bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(ListView)).top),
    );

    final item = find.byType(ItemLugar).hitTestable().first;
    final nome = tester.widget<ItemLugar>(item).lugar.nome;
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(noPainel(nome), findsOneWidget);
    leitor.dispose();
  });

  testWidgets('a bolha encolhe enquanto o dedo está nela', (tester) async {
    await abrirApp(tester);
    final escala = find.descendant(
      of: find.ancestor(
        of: find.text('Bar do Pátio'),
        matching: find.byType(EncolheAoTocar),
      ),
      matching: find.byType(AnimatedScale),
    );
    double atual() => tester.widget<AnimatedScale>(escala).scale;
    expect(atual(), 1);
    final dedo = await tester.startGesture(
      tester.getCenter(find.text('Bar do Pátio')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(atual(), 0.94);
    await dedo.cancel();
    await tester.pump();
    expect(atual(), 1);
  });

  testWidgets('leitor de tela: bolha e grupo são botões', (tester) async {
    final leitor = tester.ensureSemantics();
    await abrirApp(tester);
    final bolha = find.bySemanticsLabel(RegExp('^Bar do Pátio, bar'));
    expect(
      tester.getSemantics(bolha),
      isSemantics(isButton: true, hasTapAction: true),
    );
    tester.semantics.performAction(
      find.semantics.byLabel(RegExp('^Bar do Pátio, bar')),
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(painel, findsOneWidget);
    leitor.dispose();
  });

  for (final tamanho in const [Size(320, 568), Size(740, 360)]) {
    testWidgets('texto a 200% em ${tamanho.width.round()} dp: nada cortado', (
      tester,
    ) async {
      usarTela(tester, tamanho, texto: 2);
      final mapas = AppDeMapasFalso()..resposta = Erro(FalhaRota());
      const lugar = PontoInteresse(
        id: 'z',
        nome: 'Restaurante e Pizzaria Bela Vista do Mirante',
        categoria: Categoria.turismo,
        local: Coordenada(-23.56, -46.65),
        endereco: 'Avenida Brigadeiro Luís Antônio, 1234, Bela Vista',
      );
      await abrirApp(
        tester,
        mapas: mapas,
        lugares: LugaresFalsos(const [lugar]),
      );
      abrirPainel(tester.element(find.byType(Scaffold).first), lugar);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Como chegar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final texto
          in find
              .descendant(of: painel, matching: find.byType(Text))
              .evaluate()) {
        final area = tester.getRect(find.byWidget(texto.widget));
        expect(area.left, greaterThanOrEqualTo(0));
        expect(area.right, lessThanOrEqualTo(tamanho.width));
      }
      await tester.scrollUntilVisible(
        noPainel('Atualizado às'),
        100,
        scrollable: find.descendant(
          of: painel,
          matching: find.byType(Scrollable),
        ),
      );
      expect(noPainel('Atualizado às').hitTestable(), findsOneWidget);
    });
  }
}
