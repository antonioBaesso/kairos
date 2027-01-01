import 'package:kairos/core/result.dart';

import 'comentario.dart';

abstract interface class RepositorioComentarios {
  Future<Result<PaginaDeComentarios>> ler(String lugar, {String? depoisDe});

  /// Repetir com a mesma [chave] devolve o que o primeiro envio criou.
  Future<Result<Comentario>> publicar(
    String lugar,
    TextoPublico publico, {
    required String chave,
  });
  Future<Result<Comentario>> editar(String id, TextoPublico publico);
  Future<Result<void>> apagar(String id);
  Future<Result<void>> denunciar(String id, MotivoDaDenuncia motivo);

  /// Quantos foram escritos neste aparelho sem conta e podem ir para uma.
  Future<Result<int>> noAparelho();

  /// Passa-os para a conta, que vira a única a cuidar deles. Devolve quantos.
  Future<Result<int>> levarParaConta();

  /// Apaga tudo o que a conta escreveu. Exige a senha digitada há pouco.
  Future<Result<void>> apagarOsDaConta();
}

/// O que fica no aparelho. Uma falha aqui não impede de ler nem de comentar.
abstract interface class ComentariosGuardados {
  /// A última leitura do lugar, para consultar sem conexão.
  Future<PaginaDeComentarios?> ler(String lugar);
  Future<void> guardar(String lugar, PaginaDeComentarios pagina);

  /// Nulo até a pessoa escolher um e aceitar as regras.
  Future<String?> apelido();
  Future<void> guardarApelido(String apelido);

  /// Apaga as leituras e o apelido: a pessoa na conta mudou.
  Future<void> esquecer();

  /// A pessoa preferiu não levar os comentários do aparelho para a conta: não se
  /// pergunta de novo.
  Future<bool> deixouParaDepois();
  Future<void> deixarParaDepois();
}
