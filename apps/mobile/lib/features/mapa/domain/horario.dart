import 'package:collection/collection.dart';

/// Trecho em que o lugar abre, na hora local dele.
///
/// [dia] segue [DateTime.weekday]: 1 é segunda e 7 é domingo. Se [fecha] não
/// for maior que [abre], o trecho termina no dia seguinte.
final class Periodo {
  const Periodo({required this.dia, required this.abre, required this.fecha});

  final int dia;

  /// Minutos desde a meia-noite.
  final int abre;
  final int fecha;

  @override
  bool operator ==(Object other) =>
      other is Periodo &&
      other.dia == dia &&
      other.abre == abre &&
      other.fecha == fecha;

  @override
  int get hashCode => Object.hash(dia, abre, fecha);
}

final class Horario {
  const Horario({required this.fusoMinutos, required this.periodos});

  /// Diferença para UTC no lugar, em minutos.
  final int fusoMinutos;
  final List<Periodo> periodos;

  SituacaoHorario situacaoEm(DateTime agora) {
    final instante = agora.toUtc();
    final trechos = _trechosPertoDe(instante);
    for (final t in trechos) {
      if (instante.isBefore(t.inicio)) return Fechado(abreEm: t.inicio);
      if (instante.isBefore(t.fim)) {
        // Emendou a semana inteira: não há hora de fechar
        final semFim = t.fim.difference(t.inicio) >= const Duration(days: 7);
        return Aberto(ate: semFim ? null : t.fim);
      }
    }
    return const Fechado();
  }

  /// O período que começou ontem e ainda não terminou, na data do lugar.
  Periodo? desdeOntem(DateTime agora) {
    final local = agora.toUtc().add(Duration(minutes: fusoMinutos));
    final ontem = local.weekday == DateTime.monday
        ? DateTime.sunday
        : local.weekday - 1;
    return periodos.firstWhereOrNull(
      (p) =>
          p.dia == ontem &&
          p.fecha <= p.abre &&
          local.hour * 60 + local.minute < p.fecha,
    );
  }

  /// Períodos que começam hoje, na data do lugar.
  List<Periodo> deHoje(DateTime agora) {
    final dia = agora.toUtc().add(Duration(minutes: fusoMinutos)).weekday;
    return periodos.where((p) => p.dia == dia).sortedBy<num>((p) => p.abre);
  }

  /// Trechos em UTC de ontem até a semana que vem, em ordem e já emendados.
  List<({DateTime inicio, DateTime fim})> _trechosPertoDe(DateTime instante) {
    final fuso = Duration(minutes: fusoMinutos);
    final local = instante.add(fuso);
    final trechos = <({DateTime inicio, DateTime fim})>[];
    for (var d = -1; d <= 8; d++) {
      final dia = DateTime.utc(local.year, local.month, local.day + d);
      for (final p in periodos.where((p) => p.dia == dia.weekday)) {
        final virada = p.fecha > p.abre ? 0 : 24 * 60;
        final inicio = dia.add(Duration(minutes: p.abre)).subtract(fuso);
        final fim = dia.add(Duration(minutes: p.fecha + virada)).subtract(fuso);
        trechos.add((inicio: inicio, fim: fim));
      }
    }
    trechos.sort((a, b) => a.inicio.compareTo(b.inicio));

    final emendados = <({DateTime inicio, DateTime fim})>[];
    for (final t in trechos) {
      if (emendados.isEmpty || t.inicio.isAfter(emendados.last.fim)) {
        emendados.add(t);
      } else if (t.fim.isAfter(emendados.last.fim)) {
        emendados.last = (inicio: emendados.last.inicio, fim: t.fim);
      }
    }
    return emendados;
  }

  @override
  bool operator ==(Object other) =>
      other is Horario &&
      other.fusoMinutos == fusoMinutos &&
      const ListEquality<Periodo>().equals(other.periodos, periodos);

  @override
  int get hashCode => Object.hash(fusoMinutos, Object.hashAll(periodos));
}

sealed class SituacaoHorario {
  const SituacaoHorario();
}

final class Aberto extends SituacaoHorario {
  const Aberto({this.ate});

  /// Nulo quando não fecha.
  final DateTime? ate;

  @override
  bool operator ==(Object other) => other is Aberto && other.ate == ate;

  @override
  int get hashCode => Object.hash(Aberto, ate);
}

final class Fechado extends SituacaoHorario {
  const Fechado({this.abreEm});

  /// Nulo quando não há previsão.
  final DateTime? abreEm;

  @override
  bool operator ==(Object other) => other is Fechado && other.abreEm == abreEm;

  @override
  int get hashCode => Object.hash(Fechado, abreEm);
}
