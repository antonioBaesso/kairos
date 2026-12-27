import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';

final class AssistenteFalso implements Assistente {
  Result<Resposta> resposta = const Ok(
    Resposta(texto: 'Certo.', basica: false),
  );

  /// Quando existe, a resposta só chega depois de completado.
  Completer<void>? espera;
  final perguntas = <String>[];
  Contexto? contexto;

  @override
  Future<Result<Resposta>> responder(String mensagem, Contexto c) async {
    perguntas.add(mensagem);
    contexto = c;
    await espera?.future;
    return resposta;
  }
}
