import '../core/idioma.dart';
import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';
import 'ganchos.dart';

/// Põe os lugares escolhidos em ordem, com horários e trajetos que dão certo.
final class Agenda {
  const Agenda({required this.busca, required this.trajetos});

  final BuscaDeEtapas busca;
  final Map<Transporte, Trajetos> trajetos;

  /// Até esta distância, ir a pé é mais rápido que esperar.
  static const _aPeAte = 900.0;
  static const _aPeSemOutroJeito = 2000.0;
  static const _tentativasPorEtapa = 3;
  static const _permanenciaMinima = 30;

  Future<List<ParadaPlanejada>> call(
    PedidoDePlano pedido,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
    List<Escolha> escolhas,
    Transporte transporte, {
    bool? usarFavoritos,
  }) async {
    final paradas = <ParadaPlanejada>[];
    final usados = <String>{};
    for (final (i, etapa) in etapas.indexed) {
      final escolha = escolhas.where((e) => e.etapa == i).firstOrNull;
      var opcoes = depoisDeEscolher(
        candidatos[i],
        lugarMantido(candidatos[i], etapa)?.ponto.id ?? escolha?.id,
        usados,
      );
      final favoritos = usarFavoritos ?? false
          ? favoritosEntre(opcoes, pedido.favoritos.ids)
          : const <Candidato>[];
      // Um favorito vale mais que um lugar perto da parada anterior
      final perto = favoritos.isNotEmpty
          ? const <Candidato>[]
          : await _pertoDaAnterior(
              pedido,
              etapa,
              paradas.lastOrNull?.ponto.local,
              opcoes,
              usarFavoritos: usarFavoritos,
            );
      opcoes = [...perto.where((c) => !usados.contains(c.ponto.id)), ...opcoes];
      for (final c in opcoes.take(_tentativasPorEtapa + favoritos.length)) {
        final anterior = paradas.lastOrNull;
        final trajeto = await _chegar(
          anterior?.ponto.local ?? pedido.centro,
          c.ponto.local,
          etapa.chegada,
          // Não dá para sair antes de agora nem de aproveitar o lugar anterior
          anterior?.chegada.add(const Duration(minutes: _permanenciaMinima)) ??
              pedido.momento.instante,
          transporte,
        );
        if (trajeto == null || !_aberto(c, trajeto.chegada)) continue;
        if (anterior != null) {
          paradas.last = _ate(anterior, trajeto.saida);
        }
        usados.add(c.ponto.id);
        paradas.add(
          ParadaPlanejada(
            ponto: c.ponto,
            chegada: trajeto.chegada,
            saida: _ateFechar(
              c.ponto,
              trajeto.chegada,
              trajeto.chegada.add(Duration(minutes: etapa.minutos)),
            ),
            motivo: foraDoPedido(c, etapa)
                ? tr(
                    'Not exactly what you asked for, but it is the same kind '
                        'of place.',
                    'Não é exatamente o que você pediu, mas é o mesmo tipo '
                        'de lugar.',
                  )
                : perto.contains(c)
                ? tr(
                    'It is close to the previous stop.',
                    'Fica perto da parada anterior.',
                  )
                : c.ponto.id == escolha?.id &&
                      !falaDeOutro(
                        escolha!.motivo,
                        candidatos.expand((l) => l),
                        [c.ponto],
                      )
                ? escolha.motivo
                : c == lugarMantido([c], etapa)
                ? tr(
                    'Still in from the previous itinerary.',
                    'Continua do roteiro anterior.',
                  )
                : favoritos.contains(c)
                ? tr('One of your favorites.', 'Um dos seus favoritos.')
                : tr(
                    'An option for this time.',
                    'Uma opção para esse horário.',
                  ),
            trajeto: trajeto,
          ),
        );
        break;
      }
    }
    return paradas;
  }

  /// As opções vêm do ponto de partida. Para comer no meio do passeio, ninguém
  /// volta ao hotel: procura de novo onde a pessoa vai estar.
  Future<List<Candidato>> _pertoDaAnterior(
    PedidoDePlano pedido,
    Etapa etapa,
    Coordenada? anterior,
    List<Candidato> opcoes, {
    required bool? usarFavoritos,
  }) async {
    if (anterior == null ||
        etapa.manter != null ||
        !_comida.contains(etapa.tipo) ||
        opcoes.isNotEmpty &&
            anterior.distanciaAte(opcoes.first.ponto.local) <=
                _longeParaComer) {
      return const [];
    }
    // Sem nada que combine em lugar nenhum, o mais perto é o melhor
    final serveQualquer = !opcoes.any((c) => c.combina);
    return switch (await busca.buscar(anterior, [etapa])) {
      Ok(valor: [final achados]) => [
        for (final c in antesDeEscolher(
          achados,
          etapa,
          adultos: pedido.adultos,
          soLgbt: pedido.pediuLgbt,
          favoritos: pedido.favoritos.ids,
          usarFavoritos: usarFavoritos,
        ))
          if (c.combina || serveQualquer) c,
      ],
      _ => const [],
    };
  }

  static const _longeParaComer = 2000.0;
  static const _comida = {
    TipoEtapa.restaurante,
    TipoEtapa.cafe,
    TipoEtapa.sorveteria,
  };

  /// Aberto ao chegar e meia hora depois, para não encontrar a porta fechando.
  static bool _aberto(Candidato c, DateTime chegada) {
    final horario = c.ponto.horario;
    return horario == null ||
        horario.abertoEm(chegada) &&
            horario.abertoEm(
              chegada.add(const Duration(minutes: _permanenciaMinima)),
            );
  }

  /// A [saida], ou a hora em que o lugar fecha, se for antes. Quem chega já
  /// sabe que ele fica aberto pela permanência mínima.
  static DateTime _ateFechar(Ponto ponto, DateTime chegada, DateTime saida) {
    final horario = ponto.horario;
    if (horario == null) return saida;
    const passo = Duration(minutes: 1);
    var fim = chegada.add(const Duration(minutes: _permanenciaMinima));
    while (fim.isBefore(saida) && horario.abertoEm(fim)) {
      fim = fim.add(passo);
    }
    return fim.isBefore(saida) ? fim : saida;
  }

  /// Fica até a hora de ir para o próximo. Com muita folga, sai antes, e o
  /// tempo livre aparece entre os dois.
  static ParadaPlanejada _ate(ParadaPlanejada p, DateTime proximaSaida) {
    final folga = proximaSaida.difference(p.saida);
    return folga > const Duration(hours: 1)
        ? p
        : ParadaPlanejada(
            ponto: p.ponto,
            chegada: p.chegada,
            saida: _ateFechar(p.ponto, p.chegada, proximaSaida),
            motivo: p.motivo,
            trajeto: p.trajeto,
          );
  }

  Future<Trajeto?> _chegar(
    Coordenada de,
    Coordenada para,
    DateTime ate,
    DateTime aPartirDe,
    Transporte transporte,
  ) async {
    final naHora = await ir(de, para, ate, transporte, saindo: false);
    return naHora == null || naHora.saida.isBefore(aPartirDe)
        ? ir(de, para, aPartirDe, transporte, saindo: true)
        : naHora;
  }

  Future<Trajeto?> ir(
    Coordenada de,
    Coordenada para,
    DateTime hora,
    Transporte transporte, {
    required bool saindo,
  }) async {
    final metros = de.distanciaAte(para);
    final aPe = trajetos[Transporte.aPe];
    if (metros <= _aPeAte) return aPe?.entre(de, para, hora, saindo: saindo);
    final trajeto = await trajetos[transporte]?.entre(
      de,
      para,
      hora,
      saindo: saindo,
    );
    return trajeto == null && metros <= _aPeSemOutroJeito
        ? aPe?.entre(de, para, hora, saindo: saindo)
        : trajeto;
  }
}
