import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/plano.dart';
import 'package:kairos/features/assistente/domain/roteiro_sugerido.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/roteiros/domain/calendario_do_aparelho.dart';
import 'package:kairos/features/roteiros/domain/roteiro_agendado.dart';

import 'falsos.dart';

final class RoteirosFalsos implements RepositorioRoteiros {
  RoteirosFalsos([this.guardados = const []]);

  List<RoteiroAgendado> guardados;

  /// Presente quando o aparelho não consegue ler nem gravar.
  Falha? falha;

  /// Segura as gravações até completar.
  Completer<void>? espera;

  @override
  Future<Result<List<RoteiroAgendado>>> ler() async =>
      falha == null ? Ok(guardados) : Erro(falha!);

  @override
  Future<Result<void>> gravar(List<RoteiroAgendado> roteiros) async {
    await espera?.future;
    if (falha case final falha?) return Erro(falha);
    guardados = roteiros;
    return const Ok(null);
  }
}

final class CalendarioFalso implements CalendarioDoAparelho {
  /// Falso é a pessoa que cancelou.
  Result<bool> resposta = const Ok(true);

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final abertos = <EventoDeCalendario>[];

  @override
  Future<Result<bool>> abrir(EventoDeCalendario evento) async {
    abertos.add(evento);
    await espera?.future;
    return resposta;
  }
}

const todosOsDias = [1, 2, 3, 4, 5, 6, 7];

/// Um lugar em São Paulo, aberto nos [dias] da semana, de [abre] a [fecha], em
/// horas. Cada [passo] fica a uns 110 m do outro.
PontoInteresse lugarAberto(
  String id,
  Categoria categoria, {
  List<int> dias = todosOsDias,
  int abre = 10,
  int fecha = 24,
  int passo = 0,
  int fuso = -180,
  bool adulto = false,
}) => PontoInteresse(
  id: id,
  nome: 'Lugar $id',
  categoria: categoria,
  local: Coordenada(ondeEstou.lat + passo * 0.001, ondeEstou.lng),
  horario: Horario(
    fusoMinutos: fuso,
    periodos: [
      for (final d in dias)
        Periodo(dia: d, abre: abre * 60, fecha: fecha % 24 * 60),
    ],
  ),
  adulto: adulto,
);

/// Hora de São Paulo.
DateTime emSaoPaulo(int ano, int mes, int dia, [int hora = 0, int min = 0]) =>
    DateTime.utc(ano, mes, dia, hora + 3, min);

/// Uma hora em cada um, um depois do outro, a partir das 19h de 27/12/2026.
RoteiroSugerido sugerir(
  List<PontoInteresse> lugares, {
  Set<Categoria> tipos = const {},
  Transporte transporte = Transporte.aPe,
  int km = 2,
  bool? favoritos,
}) => RoteiroSugerido(
  visitas: [
    for (final (i, l) in lugares.indexed)
      (
        lugar: l,
        chegada: emSaoPaulo(2026, 12, 27, 19, i * 75),
        saida: emSaoPaulo(2026, 12, 27, 20, i * 75),
      ),
  ],
  transporte: transporte,
  tipos: tipos,
  km: km,
  favoritos: favoritos,
);

/// Uma hora em cada um dos [lugares], a partir de [inicio].
RoteiroAgendado marcado(
  String id,
  DateTime inicio,
  List<PontoInteresse> lugares, {
  Cidade? partida,
  bool ficticio = true,
  int retiradas = 0,
  Set<Categoria> tipos = const {},
  bool? favoritos,
  bool surpresa = false,
}) => RoteiroAgendado(
  id: id,
  inicio: inicio,
  paradas: [
    for (final (i, l) in lugares.indexed)
      ParadaAgendada(
        lugar: l,
        chegada: inicio.add(Duration(minutes: i * 75)),
        saida: inicio.add(Duration(minutes: i * 75 + 60)),
        minutos: i == 0 ? 0 : 15,
      ),
  ],
  pedidas: [
    for (final (i, l) in lugares.indexed)
      (
        lugar: l,
        chegada: inicio.add(Duration(minutes: i * 75)),
        saida: inicio.add(Duration(minutes: i * 75 + 60)),
      ),
  ],
  partida: partida,
  transporte: Transporte.aPe,
  tipos: tipos,
  km: 2,
  calculadoEm: noiteDeDomingo,
  ficticio: ficticio,
  retiradas: retiradas,
  favoritos: favoritos,
  surpresa: surpresa,
);
