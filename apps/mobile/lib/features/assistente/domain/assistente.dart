import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

/// O que o assistente leva em conta: onde, quando e o que está no mapa.
final class Contexto {
  const Contexto({
    required this.centro,
    required this.agora,
    required this.lugares,
  });

  final Coordenada centro;
  final DateTime agora;
  final List<PontoInteresse> lugares;
}

final class Sugestao {
  const Sugestao(this.lugar, this.motivo);

  /// Sempre um lugar que está no mapa.
  final PontoInteresse lugar;
  final String motivo;
}

final class Resposta {
  const Resposta({
    required this.texto,
    required this.basica,
    this.sugestoes = const [],
  });

  final String texto;
  final List<Sugestao> sugestoes;

  /// Feita por regras no aparelho, sem inteligência artificial.
  final bool basica;
}

final class FalhaAssistente extends Falha {
  const FalhaAssistente(super.mensagem);
}

abstract interface class Assistente {
  Future<Result<Resposta>> responder(String mensagem, Contexto contexto);
}
