import '../core/result.dart';
import 'ponto.dart';

/// Hora do pedido e a diferença para UTC onde a pessoa está.
final class Momento {
  const Momento(this.instante, this.fusoMinutos);

  final DateTime instante;
  final int fusoMinutos;
}

/// Um lugar que o assistente pode sugerir.
typedef PontoPerto = ({Ponto ponto, int metros});

final class Pergunta {
  const Pergunta({
    required this.mensagem,
    required this.momento,
    required this.lugares,
  });

  final String mensagem;
  final Momento momento;

  /// Os únicos lugares que podem ser citados.
  final List<PontoPerto> lugares;
}

typedef Sugestao = ({String id, String motivo});

final class Resposta {
  const Resposta({required this.texto, this.sugestoes = const []});

  final String texto;
  final List<Sugestao> sugestoes;
}

/// Quem responde: hoje, um modelo de linguagem.
abstract interface class Assistente {
  Future<Result<Resposta>> responder(Pergunta pergunta);
}
