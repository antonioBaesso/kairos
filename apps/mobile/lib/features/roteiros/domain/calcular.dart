import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'roteiro_agendado.dart';

/// O que o cálculo leva em conta além do roteiro.
final class Arredores {
  const Arredores({
    required this.lugares,
    required this.filtro,
    this.gosto = _tantoFaz,
    this.favorito = _nenhum,
  });

  /// Com o horário mais novo que se conhece.
  final List<PontoInteresse> lugares;
  final FiltroLugares filtro;

  /// Nulo para o que a pessoa disse que não quer.
  final double? Function(PontoInteresse) gosto;

  final bool Function(PontoInteresse) favorito;

  static double? _tantoFaz(PontoInteresse _) => 0;
  static bool _nenhum(PontoInteresse _) => false;
}

/// A pessoa quis os favoritos, e nenhum cabe no novo dia.
final class SemFavoritoNoDia extends Falha {
  SemFavoritoNoDia()
    : super(
        tr(
          'None of your favorites will be open at that day and time. Try another one, or go without favorites.',
          'Nenhum dos seus favoritos estará aberto nesse dia e horário. Tente '
              'outro, ou siga sem favoritos.',
        ),
      );
}

typedef Calculado = ({List<ParadaAgendada> paradas, int retiradas});

/// Quanto se espera um lugar abrir antes de procurar outro, em minutos.
const _esperas = [0, 30, 60];
const _minutosPorGosto = 8.0;

/// Refaz [r] para começar em [inicio]: fica quem estará aberto durante a
/// visita, com o mesmo intervalo entre as paradas; quem não, dá lugar a outro
/// do mesmo tipo ou, em último caso, de outro tipo aceito no roteiro. Com
/// [semFavorito], serve um roteiro que perdeu os favoritos que tinha.
Result<Calculado> calcularPara(
  DateTime inicio,
  RoteiroSugerido r, {
  required Cidade? partida,
  required Arredores arredores,
  bool semFavorito = false,
}) {
  final usar = r.favoritos ?? false;
  final novos = {for (final l in arredores.lugares) l.id: l};
  final visitas = [
    for (final v in r.visitas)
      (
        lugar: novos[v.lugar.id] ?? v.lugar,
        fica: v.saida.difference(v.chegada),
        depois: v.chegada.difference(r.visitas.first.chegada),
      ),
  ];
  final centro = partida?.centro ?? visitas.first.lugar.local;
  final doRoteiro = {for (final v in visitas) v.lugar.id};
  final outros = [
    for (final l in arredores.lugares)
      if (!doRoteiro.contains(l.id) &&
          arredores.filtro.sugere(l) &&
          (r.favoritos != false || !arredores.favorito(l)) &&
          (r.tipos.isEmpty || r.tipos.contains(l.categoria)) &&
          centro.distanciaAte(l.local) <= r.km * 1000)
        if (arredores.gosto(l) case final gosto?) (lugar: l, gosto: gosto),
  ];

  final feitas = <Parada>[];
  // O intervalo conta da primeira que ficou: a que saiu não atrasa as outras
  var daPrimeira = Duration.zero;
  final paradas = <ParadaAgendada>[];
  var (hora, onde) = (inicio, centro);
  for (final v in visitas) {
    Parada visitar(PontoInteresse l, int espera) {
      final minutos = partida == null && feitas.isEmpty
          ? 0
          : _trajeto(onde, l.local, r.transporte);
      final assimQueDer = hora.add(Duration(minutes: minutos));
      final combinado = switch (feitas.firstOrNull) {
        null => inicio,
        final primeira => primeira.chegada.add(v.depois - daPrimeira),
      };
      final chegada = emCincoMinutos(
        (assimQueDer.isAfter(combinado) ? assimQueDer : combinado).add(
          Duration(minutes: espera),
        ),
      );
      return Parada(
        lugar: l,
        chegada: chegada,
        saida: chegada.add(v.fica),
        minutosAPe: minutos,
      );
    }

    Parada? mesma() {
      if (!arredores.filtro.permite(v.lugar)) return null;
      for (final espera in _esperas) {
        final p = visitar(v.lugar, espera);
        // O tipo repetido já estava no roteiro, e não é motivo para trocar
        if (custoDaVisita(p, const []) != null) return p;
      }
      return null;
    }

    Parada? outra({required bool mesmoTipo, bool soFavoritos = false}) {
      for (final espera in _esperas) {
        (Parada, double)? melhor;
        for (final (:lugar, :gosto) in outros) {
          if ((lugar.categoria == v.lugar.categoria) != mesmoTipo ||
              soFavoritos && !arredores.favorito(lugar) ||
              // O mesmo lugar pode estar no mapa duas vezes
              feitas.any(
                (f) => f.lugar.id == lugar.id || f.lugar.nome == lugar.nome,
              )) {
            continue;
          }
          final p = visitar(lugar, espera);
          final custo = custoDaVisita(p, feitas);
          if (custo == null) continue;
          final total = custo - gosto * _minutosPorGosto;
          if (melhor == null || total < melhor.$2) melhor = (p, total);
        }
        if (melhor case (final p, _)?) return p;
      }
      return null;
    }

    final fica = mesma();
    final p =
        fica ??
        (usar
            ? outra(mesmoTipo: true, soFavoritos: true) ??
                  outra(mesmoTipo: false, soFavoritos: true)
            : null) ??
        outra(mesmoTipo: true) ??
        outra(mesmoTipo: false);
    if (p == null) continue;
    if (feitas.isEmpty) daPrimeira = v.depois;
    feitas.add(p);
    paradas.add(
      ParadaAgendada(
        lugar: p.lugar,
        chegada: p.chegada,
        saida: p.saida,
        minutos: p.minutosAPe,
        trocada: fica == null,
      ),
    );
    (hora, onde) = (p.saida, p.lugar.local);
  }
  if (paradas.isEmpty) {
    return Erro(
      FalhaRoteiro(
        tr(
          'None of these places, nor others nearby, will be open at that day and time. Try another one.',
          'Nenhum destes lugares, nem outro por perto, estará aberto nesse dia '
              'e horário. Tente outro.',
        ),
      ),
    );
  }
  if (usar &&
      !semFavorito &&
      // Quem tirou o lugar dos favoritos não fica sem poder reagendar
      visitas.any((v) => arredores.favorito(v.lugar)) &&
      !paradas.any((p) => arredores.favorito(p.lugar))) {
    return Erro(SemFavoritoNoDia());
  }
  return Ok((paradas: paradas, retiradas: visitas.length - paradas.length));
}

/// Minutos estimados pela distância, com as contas do servidor. Trecho curto é sempre a pé.
int _trajeto(Coordenada de, Coordenada para, Transporte transporte) {
  final reta = de.distanciaAte(para);
  // Ruas dão mais volta que a linha reta
  final metros = reta * 1.3;
  final (espera, porMinuto) = switch (transporte) {
    _ when reta <= 900 => (0, 75),
    Transporte.aPe => (0, 75),
    Transporte.publico => (12, 220),
    Transporte.carro => (5, 330),
  };
  return espera + (metros / porMinuto).ceil();
}
