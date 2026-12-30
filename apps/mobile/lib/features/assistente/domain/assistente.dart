import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'perfil.dart';

/// O que o assistente leva em conta: onde, quando, o que está no mapa e do que
/// a pessoa gosta.
final class Contexto {
  const Contexto({
    required this.centro,
    required this.agora,
    required this.lugares,
    this.perfil = Perfil.vazio,
  });

  final Coordenada centro;
  final DateTime agora;
  final List<PontoInteresse> lugares;
  final Perfil perfil;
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
