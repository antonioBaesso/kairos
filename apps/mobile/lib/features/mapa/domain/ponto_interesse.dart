import 'package:collection/collection.dart';

import 'coordenada.dart';
import 'horario.dart';

enum Categoria {
  balada('Balada'),
  bar('Bar'),
  restaurante('Restaurante'),
  cinema('Cinema'),
  turismo('Ponto turístico');

  const Categoria(this.nome);

  final String nome;
}

/// Evento ou sessão com hora marcada, informado pela fonte.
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

  bool aconteceEm(DateTime agora) =>
      !agora.isBefore(inicio) && agora.isBefore(fim);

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

final class PontoInteresse {
  const PontoInteresse({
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

  /// Nulos quando a fonte não informa. A tela diz isso, nunca deduz.
  final String? endereco;
  final Uri? foto;
  final Horario? horario;
  final List<Programacao> programacao;

  @override
  bool operator ==(Object other) =>
      other is PontoInteresse &&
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
