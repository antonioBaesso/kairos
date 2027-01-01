import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/favoritos_no_roteiro.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../../../apoio/assistente.dart';
import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  final bar = lugarAberto('bar', Categoria.bar);
  final fav = lugarAberto('fav', Categoria.bar, passo: 2);
  const pedido = 'roteiro de 2 horas';
  late PlanejadorFalso planejador;
  late MemoriaFalsa memoria;
  late List<String>? favoritos;
  late ProviderContainer container;
  Conversa conversa() => container.read(conversaProvider.notifier);
  List<Fala> falas() => container.read(conversaProvider).falas;
  List<String> paradas() => [
    for (final p in (falas().last as FalaDoRoteiro).paradas) p.lugar.id,
  ];

  setUp(() {
    planejador = PlanejadorFalso();
    memoria = MemoriaFalsa();
    favoritos = ['fav'];
    container = ProviderContainer(
      overrides: [
        assistenteProvider.overrideWithValue(AssistenteFalso()),
        planejadorProvider.overrideWithValue(planejador),
        repositorioMemoriaProvider.overrideWithValue(memoria),
        favoritosDaPessoaProvider.overrideWithValue(() async => favoritos),
        noMapaProvider.overrideWithValue((
          centro: ondeEstou,
          cidade: null,
          lugares: [bar, fav],
          demonstracao: false,
        )),
        relogioProvider.overrideWithValue(RelogioParado(noiteDeDomingo)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(conversaProvider, (_, _) {});
  });

  Plano plano(
    SobreFavoritos? sobre, {
    bool comParada = false,
    List<String> opcoes = const [],
  }) => Plano(
    texto: 'Motivo do servidor.',
    opcoes: opcoes,
    favoritos: sobre,
    paradas: [
      if (comParada)
        ParadaDoPlano(
          lugar: bar,
          chegada: noiteDeDomingo,
          saida: noiteDeDomingo.add(const Duration(hours: 1)),
          motivo: '',
          trajeto: Trajeto(
            modo: Transporte.aPe,
            saida: noiteDeDomingo,
            chegada: noiteDeDomingo,
          ),
        ),
    ],
  );

  group('pelas regras do app', () {
    test('pergunta antes; a resposta vale só para aquele roteiro', () async {
      await conversa().perguntar(pedido);
      expect((falas().last as FalaDosFavoritos).cabe, isTrue);
      await conversa().responderFavoritos(usar: false);
      expect(paradas(), ['bar']);
      expect((falas().last as FalaDoRoteiro).favoritos, isFalse);
      expect(falas(), hasLength(2));

      await conversa().perguntar(pedido);
      expect(falas().last, isA<FalaDosFavoritos>());
      await conversa().responderFavoritos(usar: true);
      expect(paradas(), contains('fav'));
    });

    test('sem favorito que caiba, não pergunta', () async {
      for (final nenhum in [
        <String>[],
        ['longe daqui'],
        null,
      ]) {
        favoritos = nenhum;
        await conversa().perguntar(pedido);
        expect(falas().last, isA<FalaDoRoteiro>());
      }
    });

    test('o pedido explícito dispensa a pergunta', () async {
      await conversa().perguntar('$pedido, use meus favoritos');
      expect(paradas(), contains('fav'));
      await conversa().perguntar('$pedido, sem favoritos');
      expect(paradas(), ['bar']);
    });

    test('quer usar e nenhum cabe: diz o motivo e oferece sem eles', () async {
      favoritos = [];
      await conversa().perguntar('$pedido, use meus favoritos');
      final fala = falas().last as FalaDosFavoritos;
      expect(fala.cabe, isFalse);
      expect(fala.texto, contains('distância'));
      await conversa().responderFavoritos(usar: false);
      expect(paradas(), isNotEmpty);
    });

    test('cancelar não monta nem conta como escolha', () async {
      await conversa().perguntar('$pedido com bar');
      conversa().cancelarRoteiro();
      expect(falas().last, isA<FalaCancelada>());
      expect(memoria.guardada.escolhas, isEmpty);
      await conversa().responderFavoritos(usar: true);
      expect(falas(), hasLength(2));
    });

    test('sem abrir os favoritos, não finge que os usou', () async {
      favoritos = null;
      await conversa().perguntar('$pedido, sem favoritos');
      expect(
        (falas().last as FalaComFalha).falha.mensagem,
        contains('favoritos'),
      );
    });
  });

  group('com inteligência artificial', () {
    test(
      'o servidor pede a pergunta, e o pedido volta com a resposta',
      () async {
        planejador.resposta = Ok(plano(SobreFavoritos.perguntar));
        await conversa().perguntar(pedido);
        expect((falas().last as FalaDosFavoritos).cabe, isTrue);
        expect(planejador.pedidos.single.favoritos, ['fav']);
        expect(planejador.pedidos.single.usarFavoritos, isNull);

        planejador.resposta = const Erro(FalhaAssistente('caiu'));
        await conversa().responderFavoritos(usar: true);
        planejador.resposta = Ok(plano(SobreFavoritos.usados, comParada: true));
        await conversa().tentarDeNovo();
        expect(planejador.pedidos.last.mensagem, pedido);
        expect(planejador.pedidos.last.usarFavoritos, isTrue);
        expect(falas().last, isA<FalaDoPlano>());

        // O ajuste leva a resposta do anterior, e não a impõe a um novo
        await conversa().perguntar('mais cedo');
        expect(planejador.pedidos.last.favoritosAntes, isTrue);
        expect(planejador.pedidos.last.usarFavoritos, isNull);
      },
    );

    test('nenhum cabe: o motivo é o do servidor', () async {
      planejador.resposta = Ok(plano(SobreFavoritos.nenhum));
      await conversa().perguntar('$pedido, use meus favoritos');
      expect(planejador.pedidos.single.usarFavoritos, isTrue);
      final fala = falas().last as FalaDosFavoritos;
      expect((fala.texto, fala.cabe), ('Motivo do servidor.', false));
    });

    test('responder o transporte não perde o "sem favoritos"', () async {
      planejador.resposta = Ok(plano(null, opcoes: ['Carro']));
      await conversa().perguntar('$pedido, sem favoritos');
      await conversa().perguntar('Carro');
      expect(planejador.pedidos.last.usarFavoritos, isFalse);
    });
  });
}
