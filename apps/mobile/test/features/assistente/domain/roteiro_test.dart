import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';

/// Horário e fuso do aparelho que roda o teste, todos os dias.
Horario _aberto(int abre, int fecha) => Horario(
  fusoMinutos: DateTime(2026, 12, 28).timeZoneOffset.inMinutes,
  periodos: [
    for (var dia = 1; dia <= 7; dia++)
      Periodo(dia: dia, abre: abre * 60, fecha: fecha * 60),
  ],
);

PontoInteresse _lugar(
  String nome,
  Categoria categoria, {
  double metros = 100,
  Horario? horario,
}) => PontoInteresse(
  id: nome,
  nome: nome,
  categoria: categoria,
  local: Coordenada(ondeEstou.lat + metros / 111195, ondeEstou.lng),
  horario: horario,
);

void main() {
  final manha = DateTime(2026, 12, 28, 10);

  List<Parada> montar(
    List<PontoInteresse> lugares, {
    PreferenciasRoteiro p = const PreferenciasRoteiro(),
    DateTime? agora,
  }) => montarRoteiro(
    p,
    Contexto(centro: ondeEstou, agora: agora ?? manha, lugares: lugares),
  );
  List<String> nomes(List<Parada> r) => [for (final p in r) p.lugar.nome];

  test('varia os tipos, em ordem de hora e dentro do tempo', () {
    final inicio = DateTime(2026, 12, 28, 10, 30);
    final r = montar([
      _lugar('Museu', Categoria.turismo, horario: _aberto(9, 18)),
      _lugar('Mirante', Categoria.turismo, metros: 300),
      _lugar('Cantina', Categoria.restaurante, metros: 400),
    ], agora: inicio);
    expect(nomes(r), ['Museu', 'Cantina', 'Mirante']);
    var antes = inicio;
    for (final p in r) {
      expect(p.chegada.isBefore(antes), isFalse);
      expect(p.saida.isAfter(p.chegada), isTrue);
      expect(p.chegada.minute % 5, 0);
      antes = p.saida;
    }
    expect(antes.isAfter(inicio.add(const Duration(hours: 4))), isFalse);
    expect(r.first.minutosAPe, 2);
  });

  test('não leva a lugar fechado nem que fecha durante a visita', () {
    final r = montar([
      _lugar('Fechado', Categoria.turismo, horario: _aberto(19, 22)),
      _lugar('Quase fechando', Categoria.turismo, horario: _aberto(8, 11)),
      _lugar(
        'Aberto',
        Categoria.turismo,
        metros: 1500,
        horario: _aberto(8, 20),
      ),
    ]);
    expect(nomes(r), ['Aberto']);
  });

  test('espera abrir quando ainda é cedo', () {
    final r = montar([
      _lugar('Museu', Categoria.turismo, horario: _aberto(9, 18)),
    ], agora: DateTime(2026, 12, 28, 7));
    expect(r.single.chegada, DateTime(2026, 12, 28, 9, 5));
  });

  test('sem horário, só na hora em que o tipo costuma funcionar', () {
    final lugares = [
      _lugar('Balada', Categoria.balada),
      _lugar('Museu', Categoria.turismo),
    ];
    expect(nomes(montar(lugares)), ['Museu']);
    expect(nomes(montar(lugares, agora: DateTime(2026, 12, 28, 23))), [
      'Balada',
    ]);
    // A madrugada continua a noite anterior
    expect(nomes(montar(lugares, agora: DateTime(2026, 12, 28, 1))), [
      'Balada',
    ]);
  });

  test('uma refeição a cada três horas, e não duas entradas do museu', () {
    final r = montar([
      _lugar('A', Categoria.restaurante, metros: 100),
      _lugar('B', Categoria.restaurante, metros: 300),
      _lugar('Museu', Categoria.turismo, metros: 500),
      _lugar('Prédio do museu', Categoria.turismo, metros: 530),
    ], agora: DateTime(2026, 12, 28, 12));
    expect(nomes(r), hasLength(2));
    expect(nomes(r), containsAll(['A', 'Museu']));
  });

  test('respeita distância, tipos e ritmo', () {
    final lugares = [
      for (var i = 1; i <= 8; i++)
        _lugar(
          'M$i',
          Categoria.turismo,
          metros: i * 200,
          horario: _aberto(8, 20),
        ),
      _lugar('Longe', Categoria.turismo, metros: 2500),
      _lugar('Cantina', Categoria.restaurante),
    ];
    int paradas(Ritmo ritmo) => montar(
      lugares,
      p: PreferenciasRoteiro(ritmo: ritmo, tipos: const {Categoria.turismo}),
    ).length;
    expect(paradas(Ritmo.intenso), greaterThan(paradas(Ritmo.equilibrado)));
    expect(paradas(Ritmo.equilibrado), greaterThan(paradas(Ritmo.tranquilo)));

    final longo = montar(
      lugares,
      p: const PreferenciasRoteiro(horas: 8, tipos: {Categoria.turismo}),
    );
    expect(nomes(longo), isNot(contains('Longe')));
    expect(nomes(longo), isNot(contains('Cantina')));
  });

  test('à noite começa às 19h; se já é noite, agora', () {
    final bar = [_lugar('Bar', Categoria.bar)];
    const p = PreferenciasRoteiro(aNoite: true);
    expect(montar(bar, p: p).single.chegada.hour, 19);
    expect(
      montar(bar, p: p, agora: DateTime(2026, 12, 28, 21)).single.chegada.hour,
      21,
    );
  });

  test('sem lugares, não há paradas', () => expect(montar([]), isEmpty));

  group('pedido escrito', () {
    test('lê o que a pessoa disse e completa o resto', () {
      final p = PreferenciasRoteiro.ler(
        'Monta um itinerário calmo de 6h com bar e cinema até 3 km, à noite',
      )!;
      expect(p.horas, 6);
      expect(p.km, 3);
      expect(p.ritmo, Ritmo.tranquilo);
      expect(p.tipos, {Categoria.bar, Categoria.cinema});
      expect(p.aNoite, isTrue);

      final vago = PreferenciasRoteiro.ler('faz um roteiro começando às 19h')!;
      expect(vago.horas, 4);
      expect(vago.km, 2);
      expect(vago.ritmo, Ritmo.equilibrado);
      expect(vago.tipos, isEmpty);
      expect(PreferenciasRoteiro.ler('roteiro de 90 horas')!.horas, 12);
    });

    test('outra pergunta não é roteiro', () {
      expect(PreferenciasRoteiro.ler('Onde comer agora?'), isNull);
      expect(PreferenciasRoteiro.ler('tem filme com bom roteirista?'), isNull);
    });

    test('cada escolha da tela volta igual depois de escrita', () {
      for (final horas in PreferenciasRoteiro.opcoesDeHoras) {
        for (final km in PreferenciasRoteiro.opcoesDeKm) {
          for (final ritmo in Ritmo.values) {
            for (final tipo in [null, ...Categoria.values]) {
              for (final aNoite in [true, false]) {
                final p = PreferenciasRoteiro(
                  horas: horas,
                  km: km,
                  ritmo: ritmo,
                  tipos: {?tipo},
                  aNoite: aNoite,
                );
                final lida = PreferenciasRoteiro.ler(p.porEscrito)!;
                expect(lida.horas, horas);
                expect(lida.km, km);
                expect(lida.ritmo, ritmo);
                expect(lida.tipos, {?tipo});
                expect(lida.aNoite, aNoite);
              }
            }
          }
        }
      }
    });
  });
}
