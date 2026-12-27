import '../core/result.dart';
import 'coordenada.dart';
import 'ponto.dart';

final class Area {
  const Area({required this.centro, required this.raioMetros});

  final Coordenada centro;
  final int raioMetros;
}

/// Origem de lugares: demonstração, OpenStreetMap, eventos.
abstract interface class FontePontos {
  /// Verdadeiro quando os lugares são fictícios e o app precisa avisar.
  bool get demonstracao;

  /// Crédito que o app precisa mostrar. Nulo quando a fonte não exige.
  String? get atribuicao;

  Future<Result<List<Ponto>>> buscar(Area area);
}
