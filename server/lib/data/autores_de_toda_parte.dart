import '../core/result.dart';
import '../domain/autor.dart';

/// O aparelho, sem login, ou a conta: os dois chegam no mesmo cabeçalho.
final class AutoresDeTodaParte implements Autores {
  const AutoresDeTodaParte({required this._aparelhos, this._contas});

  final Autores _aparelhos;

  /// Nulo se o servidor não está ligado a um provedor de contas.
  final Autores? _contas;

  @override
  Future<Result<Autor?>> reconhecer(String credencial) async {
    // A do aparelho tem um ponto só
    if (credencial.split('.').length != 3) {
      return _aparelhos.reconhecer(credencial);
    }
    return _contas?.reconhecer(credencial) ??
        const Erro(
          ContasIndisponiveis('as contas estão desligadas neste servidor'),
        );
  }
}
