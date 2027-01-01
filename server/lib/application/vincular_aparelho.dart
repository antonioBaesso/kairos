import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/armazem_comentarios.dart';
import '../domain/autor.dart';

/// Leva para a conta os comentários que o aparelho escreveu sem login. Eles não
/// mudam: o que muda é quem pode cuidar deles.
final class VincularAparelho {
  const VincularAparelho({
    required this._armazem,
    required this._aparelhos,
    required this._relogio,
  });

  final ArmazemDeComentarios _armazem;
  final RegistroDeAparelhos _aparelhos;
  final Relogio _relogio;

  /// Quantos comentários o aparelho tem, para saber se há o que levar.
  Future<Result<int>> contar(String credencial) async =>
      switch (await _aparelhos.conferir(credencial)) {
        Erro(:final falha) => Erro(falha),
        Ok(valor: (:final id, conta: null)) => _armazem.transacao(
          (g) async => Ok(await g.contarDoAutor(id)),
        ),
        Ok() => const Erro(NaoReconhecido('identidade não reconhecida')),
      };

  /// Devolve quantos foram. Repetir dá no mesmo.
  Future<Result<int>> vincular(Autor conta, String credencial) async {
    if (!conta.ehConta) {
      return const Erro(Proibido('entre numa conta para levar os comentários'));
    }
    switch (await _aparelhos.conferir(credencial)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Erro(NaoEncontrado('aparelho não reconhecido'));
      case Ok(valor: (:final id, conta: _)):
        return _armazem.transacao((g) async {
          if (!await g.contaAberta(conta.id)) {
            return const Erro(NaoReconhecido('esta conta foi excluída'));
          }
          // Dois pedidos juntos: o banco escolhe um, e o outro vê de quem ficou
          final dona = await g.vincular(id, conta.id, _relogio.agora());
          return dona == conta.id
              ? Ok(await g.contarDoAutor(id))
              : const Erro(Conflito('este aparelho já está em outra conta'));
        });
    }
  }
}
