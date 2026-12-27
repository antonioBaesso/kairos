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
}

final class Horario {
  const Horario({required this.fusoMinutos, required this.periodos});

  /// Diferença para UTC no lugar, em minutos.
  final int fusoMinutos;
  final List<Periodo> periodos;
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
}
