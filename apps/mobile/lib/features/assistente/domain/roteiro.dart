import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'assistente.dart';
import 'plano.dart';
import 'tema.dart';
import 'trajeto_estimado.dart';

enum Ritmo {
  tranquilo('Relaxed', 'Tranquilo', 1.4),
  equilibrado('Balanced', 'Equilibrado', 1),
  intenso('Intense', 'Intenso', 0.7);

  const Ritmo(this._ingles, this._portugues, this._demora);

  final String _ingles;
  final String _portugues;

  String get nome => tr(_ingles, _portugues);

  /// Quanto a pessoa fica em cada lugar, em relação ao comum.
  final double _demora;
}

/// O que a pessoa escolhe antes de montar um roteiro.
final class PreferenciasRoteiro {
  const PreferenciasRoteiro({
    this.horas = 4,
    this.km = 2,
    this.ritmo = Ritmo.equilibrado,
    this.tipos = const {},
    this.aNoite = false,
  });

  final int horas;

  /// Distância máxima do ponto de partida.
  final int km;
  final Ritmo ritmo;

  /// Vazio aceita qualquer tipo.
  final Set<Categoria> tipos;

  /// Começa às 19h de hoje, e não agora.
  final bool aNoite;

  static const opcoesDeHoras = [2, 4, 6, 8];
  static const opcoesDeKm = [1, 2, 3];

  /// Entende "roteiro de 6 horas, tranquilo, com bar e cinema". Nulo se
  /// [mensagem] não pede um roteiro. O que ela não disser fica no padrão.
  static PreferenciasRoteiro? ler(String mensagem) {
    final texto = simplificar(mensagem);
    if (!RegExp(r'\b(roteiros?|itinerarios?|itinerary|itineraries)\b')
        .hasMatch(texto)) {
      return null;
    }
    int? numero(String unidade, int maximo) {
      // "às 19h" é a hora de começar, e não a duração
      final n = RegExp('(?<!\\bas )\\b(\\d{1,2})[ -]?$unidade\\b')
          .firstMatch(texto)?[1];
      return n == null ? null : int.parse(n).clamp(1, maximo);
    }

    const padrao = PreferenciasRoteiro();
    return PreferenciasRoteiro(
      horas: numero('(?:h|horas?|hours?)', 12) ?? padrao.horas,
      km: numero('km', opcoesDeKm.last) ?? padrao.km,
      ritmo: texto.contains(RegExp('tranquil|calm|relax'))
          ? Ritmo.tranquilo
          : texto.contains(RegExp('intens|corrid|packed'))
          ? Ritmo.intenso
          : padrao.ritmo,
      tipos: categoriasCitadas(semRecusas(mensagem)),
      aNoite: falaDaNoite(mensagem),
    );
  }

  /// O pedido por escrito, que [ler] entende de volta.
  String get porEscrito => [
    tr(
      '$horas-hour itinerary${aNoite ? ' tonight' : ''}',
      'Roteiro de $horas ${horas == 1 ? 'hora' : 'horas'}'
          '${aNoite ? ' hoje à noite' : ''}',
    ),
    tr('${ritmo.nome.toLowerCase()} pace', 'ritmo ${ritmo.nome.toLowerCase()}'),
    tr('up to $km km', 'até $km km'),
    if (tipos.isNotEmpty)
      tr(
        'with ${[for (final c in Categoria.values)
          if (tipos.contains(c)) c.nome.toLowerCase()].join(' and ')}',
        'com ${[for (final c in Categoria.values)
          if (tipos.contains(c)) c.nome.toLowerCase()].join(' e ')}',
      ),
  ].join(', ');

  PreferenciasRoteiro com({
    int? horas,
    int? km,
    Ritmo? ritmo,
    Set<Categoria>? tipos,
    bool? aNoite,
  }) => PreferenciasRoteiro(
    horas: horas ?? this.horas,
    km: km ?? this.km,
    ritmo: ritmo ?? this.ritmo,
    tipos: tipos ?? this.tipos,
    aNoite: aNoite ?? this.aNoite,
  );
}

final class Parada {
  const Parada({
    required this.lugar,
    required this.chegada,
    required this.saida,
    required this.minutosAPe,
  });

  /// Sempre um lugar que está no mapa.
  final PontoInteresse lugar;
  final DateTime chegada;
  final DateTime saida;

  /// Do ponto anterior até aqui, estimados. A pé, a não ser que quem montou o
  /// roteiro diga outro transporte.
  final int minutosAPe;
}

/// Escolhe as paradas uma a uma: a melhor para a hora e o lugar em que a
/// pessoa estará. Só entra quem estiver aberto durante toda a visita ou, sem
/// horário informado, na hora em que o tipo de lugar costuma funcionar.
///
/// Com [usarFavoritos], eles vêm antes, e a lista sai vazia se nenhum couber;
/// com falso, ficam de fora.
List<Parada> montarRoteiro(
  PreferenciasRoteiro p,
  Contexto c, {
  Set<String> favoritos = const {},
  bool? usarFavoritos,
}) {
  bool favorito(PontoInteresse l) => favoritos.contains(l.id);
  if (usarFavoritos == null) return _montar(p, c);
  if (!usarFavoritos) return _montar(p, c, serve: (l) => !favorito(l));
  return [
        _montar(p, c, favorito: favorito),
        // O caminho mais curto pode passar da hora do único que cabe
        _montar(p, c, favorito: favorito, comecaPorFavorito: true),
      ].where((r) => r.any((p) => favorito(p.lugar))).firstOrNull ??
      const [];
}

/// Há um favorito do tipo e da distância pedidos, aberto ou não.
bool temFavoritoPorPerto(
  PreferenciasRoteiro p,
  Contexto c,
  Set<String> favoritos,
) => c.lugares.any((l) => favoritos.contains(l.id) && _noPedido(p, c, l));

bool _noPedido(PreferenciasRoteiro p, Contexto c, PontoInteresse l) =>
    (p.tipos.isEmpty || p.tipos.contains(l.categoria)) &&
    c.centro.distanciaAte(l.local) <= p.km * 1000;

bool _sempre(PontoInteresse _) => true;
bool _nunca(PontoInteresse _) => false;

List<Parada> _montar(
  PreferenciasRoteiro p,
  Contexto c, {
  bool Function(PontoInteresse) serve = _sempre,
  bool Function(PontoInteresse) favorito = _nunca,
  bool comecaPorFavorito = false,
}) {
  final comeco = _comeco(p, c.agora);
  final fim = comeco.add(Duration(hours: p.horas));
  final restantes = {
    for (final l in c.lugares)
      if (_noPedido(p, c, l) && serve(l))
        // O tipo escolhido agora vale mais que um gosto antigo
        if (c.perfil.com(l)?.nota ?? (p.tipos.isEmpty ? null : 0.0)
            case final gosto?)
          l:
              gosto * _minutosPorGosto +
              l.fama * _minutosPorFama +
              (favorito(l) ? _minutosPorFavorito : 0),
  };
  final paradas = <Parada>[];
  var (hora, onde) = (comeco, c.centro);
  while (hora.isBefore(fim)) {
    (Parada, double)? melhor;
    for (final MapEntry(key: l, value: desconto) in restantes.entries) {
      if (comecaPorFavorito && paradas.isEmpty && !favorito(l)) continue;
      final parada = visitar(l, onde, hora, p.ritmo);
      if (parada.saida.isAfter(fim)) continue;
      final custo = custoDaVisita(parada, paradas);
      if (custo == null) continue;
      if (melhor == null || custo - desconto < melhor.$2) {
        melhor = (parada, custo - desconto);
      }
    }
    if (melhor case (final parada, _)?) {
      paradas.add(parada);
      restantes.remove(parada.lugar);
      (hora, onde) = (parada.saida, parada.lugar.local);
    } else {
      // Nada aberto ainda: talvez abra daqui a pouco
      hora = hora.add(const Duration(minutes: 30));
    }
  }
  return paradas;
}

/// Quanto a pessoa andaria a mais por algo de que gosta.
const _minutosPorGosto = 8.0;
const _minutosPorFama = 4.0;
const _minutosPorFavorito = 60.0;

DateTime _comeco(PreferenciasRoteiro p, DateTime agora) {
  final local = agora.toLocal();
  return p.aNoite && local.hour >= 5 && local.hour < 19
      ? DateTime(local.year, local.month, local.day, 19)
      : agora;
}

/// Uma visita de duração comum, saindo de [de] às [hora].
Parada visitar(
  PontoInteresse l,
  Coordenada de,
  DateTime hora,
  Ritmo ritmo, [
  Transporte transporte = Transporte.aPe,
]) {
  final minutos = trajetoEstimado(de, l.local, transporte).minutos;
  final chegada = emCincoMinutos(hora.add(Duration(minutes: minutos)));
  final fica = _demora[l.categoria]! * ritmo._demora;
  return Parada(
    lugar: l,
    chegada: chegada,
    saida: chegada.add(Duration(minutes: (fica / 5).round() * 5)),
    minutosAPe: minutos,
  );
}

/// Em minutos, para somar com a caminhada: quanto menor, melhor. Nulo para
/// quem não serve, por estar fechado ou repetir as paradas de [antes].
double? custoDaVisita(Parada p, List<Parada> antes) {
  final l = p.lugar;
  final naHoraComum = _horaComum(p);
  switch (l.horario?.situacaoEm(p.chegada)) {
    case Fechado():
      return null;
    case Aberto(:final ate?) when ate.isBefore(p.saida):
      return null;
    case null when !naHoraComum:
      return null;
    case _:
  }
  var custo = p.minutosAPe.toDouble();
  if (l.horario == null) custo += 10;
  if (!naHoraComum) custo += 25;
  for (final a in antes) {
    if (a.lugar.categoria != l.categoria) continue;
    // O mesmo museu pode estar no mapa duas vezes, como terreno e prédio
    if (a.lugar.local.distanciaAte(l.local) < 60) return null;
    if (l.categoria == Categoria.restaurante &&
        p.chegada.difference(a.saida) < const Duration(hours: 3)) {
      return null;
    }
    custo += a == antes.last ? 40 : 15;
  }
  return custo;
}

/// Tempo comum de visita, em minutos.
const _demora = {
  Categoria.balada: 120,
  Categoria.bar: 60,
  Categoria.restaurante: 75,
  Categoria.cinema: 120,
  Categoria.turismo: 60,
};

/// Quando cada tipo costuma receber gente, em horas do dia. Depois de 24 é a
/// madrugada seguinte.
const _comuns = {
  Categoria.balada: [(22.0, 28.0)],
  Categoria.bar: [(17.0, 25.0)],
  Categoria.restaurante: [(11.5, 15.0), (18.5, 23.0)],
  Categoria.cinema: [(13.0, 22.0)],
  Categoria.turismo: [(9.0, 18.0)],
};

bool _horaComum(Parada p) {
  double hora(DateTime instante) {
    final local = switch (p.lugar.fusoMinutos) {
      null => instante.toLocal(),
      final fuso => instante.toUtc().add(Duration(minutes: fuso)),
    };
    return local.hour + local.minute / 60;
  }

  final chegada = hora(p.chegada);
  final fica = p.saida.difference(p.chegada).inMinutes / 60;
  return _comuns[p.lugar.categoria]!.any(
    (c) => [chegada, chegada + 24].any(
      // Metade da visita pode passar da hora
      (h) => h >= c.$1 && h + fica / 2 <= c.$2,
    ),
  );
}

/// Para cima, em 5 minutos: "15:07" daria ideia de precisão que não existe.
DateTime emCincoMinutos(DateTime hora) {
  final passou = Duration(
    minutes: hora.minute % 5,
    seconds: hora.second,
    milliseconds: hora.millisecond,
    microseconds: hora.microsecond,
  );
  return passou == Duration.zero
      ? hora
      : hora.add(const Duration(minutes: 5) - passou);
}
