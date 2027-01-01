import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/armazem_comentarios.dart';
import '../domain/autor.dart';

/// Apaga tudo o que é da conta aqui. O login, no provedor, é o app que apaga
/// depois.
final class ExcluirConta {
  const ExcluirConta({required this._armazem, required this._relogio});

  final ArmazemDeComentarios _armazem;
  final Relogio _relogio;

  /// O token de quem excluiu vale por até uma hora. Passado este prazo, não há
  /// por que lembrar que a conta existiu.
  static const lembrarPor = Duration(days: 30);

  /// Repetir dá no mesmo.
  Future<Result<void>> excluir(Autor conta) async {
    if (!conta.ehConta) {
      return const Erro(Proibido('entre na conta para excluí-la'));
    }
    return _armazem.transacao((g) async {
      // Espera o que a conta estiver escrevendo agora
      if (!await g.contaAberta(conta.id)) return const Ok(null);
      for (final c in await g.daConta(conta.id)) {
        await g.salvar(c.apagado());
      }
      final agora = _relogio.agora();
      await g.fecharConta(
        conta.id,
        agora,
        esquecer: agora.subtract(lembrarPor),
      );
      return const Ok(null);
    });
  }
}
