import 'coordenada.dart';

final class Cidade {
  const Cidade(this.nome, this.regiao, this.centro);

  final String nome;

  /// Estado ou país.
  final String regiao;
  final Coordenada centro;

  String get nomeCompleto => '$nome, $regiao';

  @override
  bool operator ==(Object other) =>
      other is Cidade &&
      other.nome == nome &&
      other.regiao == regiao &&
      other.centro == centro;

  @override
  int get hashCode => Object.hash(nome, regiao, centro);
}

abstract interface class RepositorioCidades {
  /// Cidades cujo nome ou região contém [texto]; todas se estiver vazio.
  List<Cidade> buscar(String texto);
}
