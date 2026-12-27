import 'package:collection/collection.dart';

import 'coordenada.dart';

enum Categoria { balada, bar, restaurante, cinema, turismo }

/// Trecho em que o lugar abre, na hora local dele.
/// [dia] vai de 1 (segunda) a 7 (domingo). Se [fecha] não for maior que
/// [abre], o trecho termina no dia seguinte.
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

  bool abertoEm(DateTime agora) {
    final local = agora.toUtc().add(Duration(minutes: fusoMinutos));
    final minuto = local.hour * 60 + local.minute;
    final ontem = local.weekday == 1 ? 7 : local.weekday - 1;
    return periodos.any((p) {
      final vira = p.fecha <= p.abre;
      return p.dia == local.weekday &&
              minuto >= p.abre &&
              (vira || minuto < p.fecha) ||
          vira && p.dia == ontem && minuto < p.fecha;
    });
  }

  @override
  bool operator ==(Object other) =>
      other is Horario &&
      other.fusoMinutos == fusoMinutos &&
      const ListEquality<Periodo>().equals(other.periodos, periodos);

  @override
  int get hashCode => Object.hash(fusoMinutos, Object.hashAll(periodos));
}

final class Programacao {
  const Programacao({
    required this.titulo,
    required this.descricao,
    required this.inicio,
    required this.fim,
  });

  final String titulo;
  final String descricao;
  final DateTime inicio;
  final DateTime fim;

  @override
  bool operator ==(Object other) =>
      other is Programacao &&
      other.titulo == titulo &&
      other.descricao == descricao &&
      other.inicio == inicio &&
      other.fim == fim;

  @override
  int get hashCode => Object.hash(titulo, descricao, inicio, fim);
}

final class Ponto {
  const Ponto({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.local,
    this.endereco,
    this.foto,
    this.horario,
    this.programacao = const [],
  });

  final String id;
  final String nome;
  final Categoria categoria;
  final Coordenada local;
  final String? endereco;

  /// Endereço web ou `demo:<nome>`, imagem de exemplo que o app já traz.
  final String? foto;

  /// Nulo quando a fonte não informa.
  final Horario? horario;
  final List<Programacao> programacao;

  /// O mesmo lugar, sem a programação que já terminou.
  Ponto aPartirDe(DateTime agora) => Ponto(
    id: id,
    nome: nome,
    categoria: categoria,
    local: local,
    endereco: endereco,
    foto: foto,
    horario: horario,
    programacao: [
      for (final p in programacao)
        if (p.fim.isAfter(agora)) p,
    ],
  );

  @override
  bool operator ==(Object other) =>
      other is Ponto &&
      other.id == id &&
      other.nome == nome &&
      other.categoria == categoria &&
      other.local == local &&
      other.endereco == endereco &&
      other.foto == foto &&
      other.horario == horario &&
      const ListEquality<Programacao>().equals(other.programacao, programacao);

  @override
  int get hashCode => Object.hash(
    id,
    nome,
    categoria,
    local,
    endereco,
    foto,
    horario,
    Object.hashAll(programacao),
  );
}
