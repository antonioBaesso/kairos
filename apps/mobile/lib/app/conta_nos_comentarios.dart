import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/comentarios/application/comentarios_do_lugar.dart';
import 'package:kairos/features/comentarios/domain/comentario.dart';
import 'package:kairos/features/comentarios/domain/conta_de_quem_comenta.dart';
import 'package:kairos/features/conta/application/minha_conta.dart';
import 'package:kairos/features/conta/domain/conta.dart';

/// Os comentários não conhecem a conta: daqui sai só o token dela.
final class ContaNosComentarios implements ContaDeQuemComenta {
  const ContaNosComentarios(this._ref);

  final Ref _ref;

  @override
  Future<Result<String>?> token({bool novo = false}) async =>
      switch (await _ref.read(minhaContaProvider.notifier).token(novo: novo)) {
        Erro(falha: FalhaConta(:final motivo)) => Erro(
          FalhaComentarios(switch (motivo) {
            MotivoSemConta.semConexao => MotivoSemComentario.semConexao,
            MotivoSemConta.muitasTentativas => MotivoSemComentario.demais,
            MotivoSemConta.sessaoExpirada => MotivoSemComentario.sessaoTerminou,
            _ => MotivoSemComentario.foraDoAr,
          }),
        ),
        final r => r,
      };

  @override
  Future<void> recusada() => _ref.read(minhaContaProvider.notifier).expirou();
}

/// Quando muda quem está na conta, o que era "meu" não é mais: nada do que foi
/// lido ou guardado por uma pessoa aparece para outra.
final trocaDeContaProvider = Provider<void>((ref) {
  String? ultima;
  ref.listen(minhaContaProvider, (antes, agora) {
    final quem = _quem(agora);
    final outra = quem != null && ultima != null && quem != ultima;
    ultima = quem ?? ultima;
    if (antes == null || antes is ContaCarregando || agora is ContaCarregando) {
      return;
    }
    if (_quem(antes) == quem) return;
    ref
      ..invalidate(comentariosDoLugarProvider)
      ..read(comentariosGuardadosProvider).esquecer();
    // Se a sessão terminou sozinha, a pessoa pode estar no meio de um texto, e
    // ele espera por ela. Por outra, não
    if (outra || agora is SemConta && !agora.expirou) {
      ref.read(rascunhosProvider).clear();
    }
  });
});

String? _quem(EstadoConta estado) => switch (estado) {
  ComConta(:final conta) => conta.id,
  _ => null,
};
