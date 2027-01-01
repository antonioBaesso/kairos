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
}
