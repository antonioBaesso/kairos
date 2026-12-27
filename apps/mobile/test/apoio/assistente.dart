import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/plano.dart';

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

final class PlanejadorFalso implements Planejador {
  Result<Plano?> resposta = const Ok(null);
  final pedidos = <PedidoDePlano>[];

  @override
  Future<Result<Plano?>> planejar(PedidoDePlano pedido) async {
    pedidos.add(pedido);
    return resposta;
  }
}

final class MemoriaFalsa implements RepositorioMemoria {
  MemoriaFalsa([this.guardada = const Memoria()]);

  Memoria guardada;
  bool falhar = false;

  @override
  Future<Memoria> ler() async => guardada;

  @override
  Future<Result<void>> gravar(Memoria memoria) async {
    if (falhar) return const Erro(FalhaMemoria());
    guardada = memoria;
    return const Ok(null);
  }
}
