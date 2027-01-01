import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

/// Para o que é a fala: o serviço reconhece melhor sabendo.
enum UsoDaVoz { busca, mensagem }

enum MotivoSemVoz { semPermissao, indisponivel, nadaOuvido, semRede, erro }

final class FalhaVoz extends Falha {
  FalhaVoz(this.motivo)
    : super(switch (motivo) {
        MotivoSemVoz.semPermissao => tr(
          "Kairos can't use the microphone. You can allow it in the settings, or keep typing.",
          'O Kairos não pode usar o microfone. Dá para liberar nos ajustes, '
              'ou continuar digitando.',
        ),
        MotivoSemVoz.indisponivel => tr(
          "This device has no voice recognition available. You can keep typing.",
          'Este aparelho não tem reconhecimento de voz disponível. Dá para '
              'continuar digitando.',
        ),
        MotivoSemVoz.nadaOuvido => tr(
          "I didn't catch that. Try again, closer to the microphone.",
          'Não deu para entender. Tente de novo, mais perto do microfone.',
        ),
        MotivoSemVoz.semRede => tr(
          'Voice recognition needs the internet right now. Check your connection, or keep typing.',
          'O reconhecimento de voz precisa da internet agora. Confira sua '
              'conexão, ou continue digitando.',
        ),
        MotivoSemVoz.erro => tr(
          'Voice recognition failed. Try again, or keep typing.',
          'O reconhecimento de voz falhou. Tente de novo, ou continue '
              'digitando.',
        ),
      });

  final MotivoSemVoz motivo;
}

/// O reconhecimento de voz do aparelho. O Kairos só recebe o texto: o áudio não
/// passa por ele.
abstract interface class ServicoDeVoz {
  Future<bool> temPermissao();

  /// Deixa tudo pronto para ouvir. Sem permissão, mostra o pedido do sistema.
  Future<Result<void>> preparar();

  /// Grava enquanto houver quem escute. Manda o texto todo a cada novidade e
  /// termina quando a pessoa para de falar ou depois de [parar]. Uma falha vem
  /// antes do fim. Deixar de escutar cancela e descarta.
  Stream<Result<String>> ouvir(Idioma idioma, UsoDaVoz uso);

  /// Para de gravar. O que já foi dito ainda chega por [ouvir].
  Future<void> parar();

  Future<void> abrirAjustes();
}
