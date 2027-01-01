import 'package:kairos/core/result.dart';
import 'package:kairos/features/visitados/domain/visita.dart';

final class VisitadosFalsos implements RepositorioVisitados {
  VisitadosFalsos([this.guardados = const []]);

  List<Visita> guardados;

  /// Presente quando o aparelho não consegue ler nem gravar.
  Falha? falha;

  @override
  Future<Result<List<Visita>>> ler() async =>
      falha == null ? Ok(guardados) : Erro(falha!);

  @override
  Future<Result<void>> gravar(List<Visita> visitas) async {
    if (falha case final falha?) return Erro(falha);
    guardados = visitas;
    return const Ok(null);
  }
}
