import 'package:collection/collection.dart';
import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

/// O que impede de agendar, abrir ou guardar um roteiro.
final class FalhaRoteiro extends Falha {
  const FalhaRoteiro(super.mensagem);
}

final class ParadaAgendada {
  ParadaAgendada({
    required PontoInteresse lugar,
    required this.chegada,
    required this.saida,
    required this.minutos,
    this.trocada = false,
  }) : lugar = _copia(lugar);

  /// Como era quando o roteiro foi calculado.
  final PontoInteresse lugar;
  final DateTime chegada;
  final DateTime saida;

  /// Do ponto anterior até aqui, estimados.
  final int minutos;

  /// Entrou no lugar de outra, que não servia no novo dia. A outra não é dita:
  /// ela pode ser um lugar adulto.
  final bool trocada;

  /// A programação é de um dia só, e contatos envelhecem.
  static PontoInteresse _copia(PontoInteresse l) => PontoInteresse(
    id: l.id,
    nome: l.nome,
    categoria: l.categoria,
    local: l.local,
    endereco: l.endereco,
    foto: l.foto,
    creditoFoto: l.creditoFoto,
    horario: l.horario,
    fusoMinutos: l.fusoMinutos,
    adulto: l.adulto,
  );

  @override
  bool operator ==(Object other) =>
      other is ParadaAgendada &&
      other.lugar == lugar &&
      other.chegada == chegada &&
      other.saida == saida &&
      other.minutos == minutos &&
      other.trocada == trocada;

  @override
  int get hashCode => Object.hash(lugar, chegada, saida, minutos, trocada);
}

/// Uma parada no momento em que foi para o calendário do aparelho.
typedef Envio = ({String lugar, DateTime inicio, DateTime fim});

/// Roteiro marcado para um dia. Não muda sozinho: vale o que foi calculado em
/// [calculadoEm], até a pessoa pedir outro cálculo.
final class RoteiroAgendado {
  RoteiroAgendado({
    required this.id,
    required this.inicio,
    required List<ParadaAgendada> paradas,
    required List<Visita> pedidas,
    required this.partida,
    required this.transporte,
    required this.tipos,
    required this.km,
    required this.calculadoEm,
    required this.ficticio,
    this.retiradas = 0,
    this.favoritos,
    this.surpresa = false,
    Set<Envio> enviados = const {},
  }) : assert(paradas.isNotEmpty && pedidas.isNotEmpty),
       pedidas = List.unmodifiable([
         for (final (:lugar, :chegada, :saida) in pedidas)
           (
             lugar: ParadaAgendada._copia(lugar),
             chegada: chegada,
             saida: saida,
           ),
       ]),
       enviados = Set.unmodifiable(enviados),
       paradas = List.unmodifiable(paradas);

  static const maximoDeDias = 90;

  final String id;
  final DateTime inicio;
  final List<ParadaAgendada> paradas;

  /// As do roteiro original, de onde parte todo cálculo: a que não serviu num
  /// dia pode voltar em outro.
  final List<Visita> pedidas;

  /// A cidade que a pessoa explorava. Nula quando ela montou o roteiro de onde
  /// estava: ninguém garante que ela estará lá no dia, e o app promete não
  /// guardar a localização. Aí o roteiro começa na primeira parada.
  final Cidade? partida;
  final Transporte transporte;

  /// Vazio aceita qualquer tipo.
  final Set<Categoria> tipos;
  final int km;
  final DateTime calculadoEm;
  final bool ficticio;

  /// Paradas que não serviam no novo dia e ficaram sem outra no lugar.
  final int retiradas;

  /// Se a pessoa quis usar os favoritos dela. Nulo se ninguém perguntou.
  final bool? favoritos;

  /// Veio do "Me surpreenda": ao trocar uma parada, nada conhecido entra.
  final bool surpresa;

  /// O que a pessoa abriu no calendário do aparelho. Não se sabe se ela salvou.
  final Set<Envio> enviados;

  static Envio _envio(ParadaAgendada p) =>
      (lugar: p.lugar.id, inicio: p.chegada, fim: p.saida);

  bool enviada(ParadaAgendada p) => enviados.contains(_envio(p));

  /// Há no calendário do aparelho uma parada que já não é deste roteiro.
  bool get mudouDepoisDoEnvio =>
      enviados.difference(paradas.map(_envio).toSet()).isNotEmpty;

  RoteiroAgendado comEnvio(ParadaAgendada p) => RoteiroAgendado(
    id: id,
    inicio: inicio,
    paradas: paradas,
    pedidas: pedidas,
    partida: partida,
    transporte: transporte,
    tipos: tipos,
    km: km,
    calculadoEm: calculadoEm,
    ficticio: ficticio,
    retiradas: retiradas,
    favoritos: favoritos,
    surpresa: surpresa,
    enviados: {...enviados, _envio(p)},
  );

  bool futuroEm(DateTime agora) => inicio.isAfter(agora);

  DateTime get fim => paradas.last.saida;

  /// Do lugar visitado; nulo usa o do aparelho.
  int? get fusoMinutos => fusoDe(paradas.map((p) => p.lugar));

  Dia get dia => diaDe(horaLocal(inicio, fusoMinutos));

  bool sobrepoe(RoteiroAgendado outro) =>
      inicio.isBefore(outro.fim) && outro.inicio.isBefore(fim);

  /// Falso quando há nele um lugar que a pessoa escondeu.
  bool permitidoPor(FiltroLugares filtro) =>
      paradas.every((p) => filtro.permite(p.lugar));

  @override
  bool operator ==(Object other) =>
      other is RoteiroAgendado &&
      other.id == id &&
      other.inicio == inicio &&
      const ListEquality<ParadaAgendada>().equals(other.paradas, paradas) &&
      const ListEquality<Visita>().equals(other.pedidas, pedidas) &&
      other.partida == partida &&
      other.transporte == transporte &&
      const SetEquality<Categoria>().equals(other.tipos, tipos) &&
      other.km == km &&
      other.calculadoEm == calculadoEm &&
      other.ficticio == ficticio &&
      other.retiradas == retiradas &&
      other.favoritos == favoritos &&
      other.surpresa == surpresa &&
      const SetEquality<Envio>().equals(other.enviados, enviados);

  @override
  int get hashCode => Object.hash(
    id,
    inicio,
    Object.hashAll(paradas),
    Object.hashAll(pedidas),
    partida,
    transporte,
    const SetEquality<Categoria>().hash(tipos),
    km,
    calculadoEm,
    ficticio,
    retiradas,
    favoritos,
    surpresa,
    const SetEquality<Envio>().hash(enviados),
  );
}

int? fusoDe(Iterable<PontoInteresse> lugares) =>
    lugares.map((l) => l.fusoMinutos).nonNulls.firstOrNull;

/// O instante de [dia] às [hora]:[minuto] no fuso do lugar, se der para agendar.
Result<DateTime> validarQuando({
  required Dia dia,
  required int hora,
  required int minuto,
  required int? fusoMinutos,
  required DateTime agora,
}) {
  if (!diaExiste(dia) || hora < 0 || hora > 23 || minuto < 0 || minuto > 59) {
    return Erro(
      FalhaRoteiro(
        tr(
          "That date or time doesn't exist. Choose another one.",
          'Essa data ou esse horário não existe. Escolha outro.',
        ),
      ),
    );
  }
  final faltam = diasEntre(diaDe(horaLocal(agora, fusoMinutos)), dia);
  final inicio = fusoMinutos == null
      ? DateTime(dia.ano, dia.mes, dia.dia, hora, minuto).toUtc()
      : DateTime.utc(
          dia.ano,
          dia.mes,
          dia.dia,
          hora,
          minuto,
        ).subtract(Duration(minutes: fusoMinutos));
  if (faltam < 0 || inicio.isBefore(agora)) {
    return Erro(
      FalhaRoteiro(
        tr(
          'That time has already passed. Choose a later one.',
          'Esse horário já passou. Escolha um mais tarde.',
        ),
      ),
    );
  }
  if (faltam > RoteiroAgendado.maximoDeDias) {
    return Erro(
      FalhaRoteiro(
        tr(
          'You can schedule up to ${RoteiroAgendado.maximoDeDias} days ahead.',
          'Dá para agendar até ${RoteiroAgendado.maximoDeDias} dias à frente.',
        ),
      ),
    );
  }
  return Ok(inicio);
}

/// Os roteiros ficam só no aparelho.
abstract interface class RepositorioRoteiros {
  Future<Result<List<RoteiroAgendado>>> ler();
  Future<Result<void>> gravar(List<RoteiroAgendado> roteiros);
}
