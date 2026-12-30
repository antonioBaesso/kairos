import '../core/idioma.dart';
import '../core/result.dart';
import '../domain/assistente.dart';
import '../domain/coordenada.dart';
import '../domain/fonte_pontos.dart';
import '../domain/ponto.dart';
import 'buscar_pontos.dart';

/// Pergunta ao assistente sobre lugares que o servidor conhece.
final class Perguntar {
  const Perguntar({required this.buscarPontos, required this.assistente});

  final BuscarPontos buscarPontos;

  /// Nulo, o app usa as regras dele, no modo básico. É como o servidor roda: a
  /// IA fica em `Planejar`.
  final Assistente? assistente;

  static const _maximoDeSugestoes = 4;

  /// [ids] são os lugares carregados no app; o que não estiver na fonte é
  /// ignorado. Devolve nulo no modo básico.
  Future<Result<Resposta?>> call({
    required String mensagem,
    required Area area,
    required Momento momento,
    required Set<String> ids,
  }) async {
    final assistente = this.assistente;
    if (assistente == null) return const Ok(null);
    final List<PontoPerto> lugares;
    switch (await buscarPontos(area, Categoria.values.toSet())) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        lugares = [
          for (final p in valor.pontos)
            if (ids.contains(p.ponto.id)) _perto(p.ponto, area.centro),
        ];
    }
    if (lugares.isEmpty) {
      return Ok(
        Resposta(
          texto: tr(
            "I couldn't find any loaded places around here.",
            'Não encontrei lugares carregados por aqui.',
          ),
        ),
      );
    }
    final resultado = await assistente.responder(
      Pergunta(mensagem: mensagem, momento: momento, lugares: lugares),
    );
    return switch (resultado) {
      Erro(:final falha) => Erro(falha),
      Ok(:final valor) => Ok(_soConhecidos(valor, lugares)),
    };
  }

  static PontoPerto _perto(Ponto ponto, Coordenada centro) =>
      (ponto: ponto, metros: centro.distanciaAte(ponto.local).round());

  /// O modelo pode inventar ou repetir um id.
  static Resposta _soConhecidos(Resposta r, List<PontoPerto> lugares) {
    final restantes = {for (final l in lugares) l.ponto.id};
    return Resposta(
      texto: r.texto,
      sugestoes: [
        for (final s in r.sugestoes)
          if (restantes.remove(s.id)) s,
      ].take(_maximoDeSugestoes).toList(),
    );
  }
}
