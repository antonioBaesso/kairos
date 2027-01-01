import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';

final class Comentario {
  const Comentario({
    required this.id,
    required this.apelido,
    required this.texto,
    required this.criadoEm,
    this.editadoEm,
    this.meu = false,
    this.oculto = false,
  });

  final String id;
  final String apelido;
  final String texto;
  final DateTime criadoEm;
  final DateTime? editadoEm;
  final bool meu;

  /// Saiu da lista depois de denúncias. Só quem escreveu ainda o vê.
  final bool oculto;
}

final class PaginaDeComentarios {
  const PaginaDeComentarios({
    required this.total,
    required this.comentarios,
    required this.lidaEm,
    this.proximo,
    this.meus = const [],
  });

  /// Todos os visíveis, não só os desta página.
  final int total;
  final List<Comentario> comentarios;
  final DateTime lidaEm;

  /// De onde continua. Nulo na última.
  final String? proximo;

  /// Os da pessoa, mesmo fora da página ou ocultos. Costuma ser um; quem levou
  /// comentários para a conta pode ter mais.
  final List<Comentario> meus;

  Comentario? get meu => meus.firstOrNull;
}

/// [ficticio] é de demonstração: fica só no aparelho.
typedef LugarComentado = ({String id, bool ficticio});

typedef TextoPublico = ({String apelido, String texto});

enum MotivoDaDenuncia { ofensivo, spam, falso, privacidade, outro }

enum MotivoSemComentario {
  semConexao,
  foraDoAr,
  demais,
  jaComentou,
  recusado,
  naoExiste,

  /// O servidor não reconhece mais este aparelho como quem escreveu.
  semDireito,

  /// Quem entrou numa conta só escreve depois de confirmar o e-mail dela.
  emailNaoConfirmado,

  /// O servidor não aceita mais a sessão de quem entrou numa conta.
  sessaoTerminou,

  /// O servidor já apagou tudo da conta, mas faltou apagar o login.
  contaExcluida,
}

final class FalhaComentarios extends Falha {
  const FalhaComentarios(this.motivo) : super('');

  final MotivoSemComentario motivo;

  /// Na língua de agora, e não na de quando falhou.
  @override
  String get mensagem => switch (motivo) {
    MotivoSemComentario.semConexao => tr(
      'No connection to the server. Check your internet and try again.',
      'Sem conexão com o servidor. Confira sua internet e tente de novo.',
    ),
    MotivoSemComentario.foraDoAr => tr(
      'Comments are unavailable right now.',
      'Os comentários estão fora do ar agora.',
    ),
    MotivoSemComentario.demais => tr(
      'Too many tries in a row. Wait a while and try again.',
      'Muitas tentativas seguidas. Espere um pouco e tente de novo.',
    ),
    MotivoSemComentario.jaComentou => tr(
      "You've already commented on this place. Edit your comment instead.",
      'Você já comentou neste lugar. Edite o seu comentário.',
    ),
    MotivoSemComentario.recusado => tr(
      "The text wasn't accepted. Use only plain text, with no links.",
      'O texto não foi aceito. Use só texto, sem links.',
    ),
    MotivoSemComentario.naoExiste => tr(
      'This comment no longer exists.',
      'Este comentário não existe mais.',
    ),
    MotivoSemComentario.semDireito => tr(
      "This device can't change this comment anymore. It's still public.",
      'Este aparelho não pode mais mudar este comentário. Ele continua '
          'público.',
    ),
    MotivoSemComentario.sessaoTerminou => tr(
      'Your session has expired. Sign in again in Settings, Account. What you wrote is still here.',
      'Sua sessão terminou. Entre de novo em Configurações, Conta. O que você '
          'escreveu continua aqui.',
    ),
    MotivoSemComentario.contaExcluida => tr(
      "Deleting this account wasn't finished. Delete it again in Settings, Account.",
      'A exclusão desta conta não terminou. Exclua-a de novo em Configurações, '
          'Conta.',
    ),
    MotivoSemComentario.emailNaoConfirmado => tr(
      'Verify your email to write with your account. We sent you a link.',
      'Confirme o seu e-mail para escrever com a sua conta. Enviamos um link '
          'para você.',
    ),
  };
}

/// Conta como o servidor.
int tamanhoDe(String texto) => texto.trim().runes.length;

const maximoDoTexto = 500;
const minimoDoApelido = 2;
const maximoDoApelido = 30;

bool textoCabe(String texto) =>
    tamanhoDe(texto) >= 1 && tamanhoDe(texto) <= maximoDoTexto;

bool apelidoCabe(String apelido) =>
    tamanhoDe(apelido) >= minimoDoApelido &&
    tamanhoDe(apelido) <= maximoDoApelido;
