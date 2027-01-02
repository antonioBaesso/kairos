import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/assistente.dart';
import '../domain/plano.dart';
import '../domain/surpresa.dart';
import '../domain/trajeto_estimado.dart';
import 'conversa.dart';
import 'memoria.dart';

/// Os favoritos, os lugares das viagens e os visitados. Nulo se não der para abri-los.
/// Ligado em `app/`.
final lugaresGuardadosProvider =
    Provider<Future<List<PontoInteresse>?> Function()>(
      (ref) =>
          () async => const [],
    );

typedef BuscaMaisLonge = Future<Result<List<PontoInteresse>>> Function(
  Coordenada centro,
  int km, {
  int alemDe,
});

/// Lugares até `km`, e só os que passam de `alemDe`, também em km: os de perto
/// já estão no mapa. Ligado em `app/`.
final buscaMaisLongeProvider = Provider<BuscaMaisLonge>(
  (ref) => throw StateError('buscaMaisLongeProvider precisa ser injetado'),
);

final surpreenderProvider = Provider(Surpreender.new);

/// Monta a surpresa pelas regras do app, com ou sem inteligência artificial:
/// assim, o que fica de fora não depende do modelo.
final class Surpreender {
  Surpreender(this._ref);

  final Ref _ref;

  /// As desta sessão, para "outra surpresa" não repetir.
  final _anteriores = <String>{};

  /// O mapa carrega até aqui.
  static const _kmDoMapa = 3;

  Future<Fala> call(PedidoDeSurpresa pedido, List<Fala> antes) async {
    final mapa = _ref.read(noMapaProvider);
    final centro = mapa.centro;
    if (centro == null) return FalaComFalha(semLocal);
    final guardados = await _ref.read(lugaresGuardadosProvider)();
    if (guardados == null) {
      // Sem eles, um favorito poderia aparecer como novidade
      return FalaComFalha(
        FalhaAssistente(
          tr(
            "Couldn't open your favorites, trips and visited places.",
            'Não foi possível abrir seus favoritos, viagens e lugares '
                'visitados.',
          ),
        ),
      );
    }
    final memoria = await _ref.read(memoriaProvider.notifier).pronta();
    final conhecidos = Conhecidos(
      guardados: guardados,
      jaSugeridos: {
        ..._anteriores,
        for (final f in antes) ...lugaresDe(f).map((l) => l.id),
      },
      memoria: memoria,
    );
    final agora = _ref.read(relogioProvider).agora();
    final inicio = pedido.inicio ?? agora;
    final transporte =
        memoria.naCidade(_ref.read(cidadeDoTransporteProvider)).transporte ??
        memoria.transporte ??
        Transporte.publico;

    Surpresa? sortear(List<PontoInteresse> lugares, int km, int quantas) {
      final paradas = sortearParadas(
        [
          for (final l in lugares)
            if (conhecidos.surpreende(l) && !pedido.recusa(l)) l,
        ],
        centro: centro,
        inicio: inicio,
        km: km,
        transporte: transporte,
        sorte: _ref.read(aleatorioProvider),
        quantas: quantas,
      );
      return paradas.isEmpty
          ? null
          : Surpresa(
              paradas: paradas,
              pedido: pedido,
              km: km,
              transporte: transporte,
              modoDaPrimeira: trajetoEstimado(
                centro,
                paradas.first.lugar.local,
                transporte,
              ).modo,
              costume: memoria.costumes.firstOrNull,
            );
    }

    FalaDaSurpresa mostrar(Surpresa s) {
      _anteriores.addAll(s.paradas.map((p) => p.lugar.id));
      return FalaDaSurpresa(s);
    }

    const duas = PedidoDeSurpresa.paradas;
    if (pedido.km <= _kmDoMapa) {
      if (sortear(mapa.lugares, pedido.km, duas) case final s?) {
        return mostrar(s);
      }
    }
    final km = pedido.km <= _kmDoMapa ? PedidoDeSurpresa.kmAmpliado : pedido.km;
    switch (await _ref.read(buscaMaisLongeProvider)(
      centro,
      km,
      // O mapa pode ainda não ter carregado
      alemDe: mapa.lugares.isEmpty ? 0 : _kmDoMapa,
    )) {
      case Ok(valor: final achados):
        final lugares = [
          ...{
            for (final l in [...mapa.lugares, ...achados]) l.id: l,
          }.values,
        ];
        // Só diz que foi mais longe quando precisou ir
        final s =
            sortear(lugares, pedido.km, duas) ??
            sortear(lugares, km, duas) ??
            sortear(lugares, pedido.km, 1) ??
            sortear(lugares, km, 1);
        return s == null ? FalaSemSurpresa(pedido) : mostrar(s);
      case Erro(:final falha):
        final s = pedido.km <= _kmDoMapa
            ? sortear(mapa.lugares, pedido.km, 1)
            : null;
        return s == null ? FalaComFalha(falha) : mostrar(s);
    }
  }
}
