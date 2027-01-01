import '../core/result.dart';
import '../domain/autor.dart';
import '../domain/vinculos.dart';

/// O aparelho, sem login, ou a conta: os dois chegam no mesmo cabeçalho.
final class AutoresDeTodaParte implements Autores {
  const AutoresDeTodaParte({
    required this._aparelhos,
    required this._vinculos,
    this._contas,
  });

  final Autores _aparelhos;
  final Vinculos _vinculos;

  /// Nulo se o servidor não está ligado a um provedor de contas.
  final Autores? _contas;

  @override
  Future<Result<Autor?>> reconhecer(String credencial) async {
    // A do aparelho tem um ponto só
    if (credencial.split('.').length != 3) {
      return _aparelhos.reconhecer(credencial);
    }
    final contas = _contas;
    if (contas == null) {
      return const Erro(
        ContasIndisponiveis('as contas estão desligadas neste servidor'),
      );
    }
    switch (await contas.reconhecer(credencial)) {
      case Ok(valor: final conta?):
        return switch (await _vinculos.aparelhosDa(conta.id)) {
          Ok(valor: final aparelhos) => Ok(
            Autor.conta(
              conta.id,
              confirmado: conta.confirmado,
              entrouHaPouco: conta.entrouHaPouco,
              aparelhos: aparelhos ?? const {},
              excluida: aparelhos == null,
            ),
          ),
          Erro(:final falha) => Erro(falha),
        };
      case final r:
        return r;
    }
  }
}
