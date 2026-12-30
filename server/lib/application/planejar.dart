import '../core/idioma.dart';
import '../core/result.dart';
import '../domain/coordenada.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';
import 'ganchos.dart';

/// Conduz um pedido de roteiro: o modelo entende e escolhe; o código busca os
/// lugares, calcula os horários e confere tudo.
final class Planejar {
  const Planejar({
    required this.planejador,
    required this.busca,
    required this.trajetos,
  });

  final Planejador planejador;
  final BuscaDeEtapas busca;
  final Map<Transporte, Trajetos> trajetos;

  /// Até esta distância, ir a pé é mais rápido que esperar.
  static const _aPeAte = 900.0;
  static const _aPeSemOutroJeito = 2000.0;
  static const _tentativasPorEtapa = 3;
  static const _permanenciaMinima = 30;

  /// Devolve nulo quando a cota do modelo acabou: o app usa o modo básico.
  Future<Result<Plano?>> call(PedidoDePlano pedido) async {
    final Entendido entendido;
    switch (await planejador.entender(pedido)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Ok(null);
      case Ok(:final valor?):
        entendido = valor;
    }
    final aprendidos = antesDeGuardar(entendido.aprendidos, pedido.gostos);
    // O que o app já sabia não é novidade
    final aprendeuTransporte = entendido.transporte == pedido.transporte
        ? null
        : entendido.transporte;
    Plano falar(Acao acao, String texto, [List<String> opcoes = const []]) =>
        Plano(
          acao: acao,
          texto: texto,
          opcoes: opcoes,
          aprendidos: aprendidos,
          transporte: aprendeuTransporte,
        );
    if (entendido.acao != Acao.roteiro || entendido.etapas.isEmpty) {
      return Ok(falar(entendido.acao, entendido.texto, entendido.opcoes));
    }
    final etapas = antesDeBuscar(
      entendido.etapas,
      pedido.mensagem,
      ditos: [
        ...pedido.gostos,
        for (final f in pedido.conversa)
          if (f.daPessoa) f.texto,
      ],
    );
    final naoSei = tr(
      "I can't search for that kind of place yet.",
      'Ainda não sei procurar esse tipo de lugar.',
    );
    if (etapas.isEmpty) return Ok(falar(Acao.conversa, naoSei));
    final transporte = entendido.transporte ?? pedido.transporte;
    if (transporte == null) {
      return Ok(
        falar(
          Acao.pergunta,
          tr(
            'How do you like to get around?',
            'Como você prefere se deslocar?',
          ),
          [
            tr('Public transport', 'Transporte público'),
            tr('Car', 'Carro'),
            tr('On foot', 'A pé'),
          ],
        ),
      );
    }

    final soLgbt = pediuLgbt(pedido);
    final bool escondidos;
    final List<List<Candidato>> candidatos;
    switch (await busca.buscar(pedido.centro, etapas)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        candidatos = [
          for (final (i, etapa) in etapas.indexed)
            antesDeEscolher(
              valor[i],
              etapa,
              adultos: pedido.adultos,
              soLgbt: soLgbt,
            ),
        ];
        escondidos =
            !pedido.adultos && valor.any((l) => l.any((c) => c.ponto.adulto));
    }
    final nada = escondidos
        ? tr(
            'I only found adult places for this plan. To see them, turn on '
                '"Show adult places" in the settings.',
            'Só achei lugares adultos para esse plano. Para vê-los, ligue '
                '"Mostrar lugares adultos" nas configurações.',
          )
        : soLgbt && etapas.any((e) => e.lgbt)
        ? tr(
            "I couldn't find LGBT places on the map for this plan and time. "
                'Want to try another time or another kind of outing?',
            'Não achei no mapa lugares LGBT para esse plano e horário. Quer '
                'tentar outro horário ou outro tipo de passeio?',
          )
        : tr(
            "I couldn't find open places for this plan. Want to try another time "
                'or another kind of outing?',
            'Não achei lugares abertos para esse plano. Quer tentar '
                'outro horário ou outro tipo de passeio?',
          );
    if (candidatos.every((c) => c.isEmpty)) {
      return Ok(falar(Acao.conversa, nada));
    }

    final Montagem montagem;
    switch (await planejador.montar(pedido, etapas, candidatos)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: null):
        return const Ok(null);
      case Ok(:final valor?):
        montagem = valor;
    }
    final paradas = await _agendar(
      pedido,
      etapas,
      candidatos,
      montagem.escolhas,
      transporte,
    );
    if (paradas.isEmpty) return Ok(falar(Acao.conversa, nada));
    final foraDoPedido = {
      for (final (i, l) in candidatos.indexed)
        for (final c in l)
          if (_foraDoPedido(c, etapas[i])) c.ponto.id,
    };
    return Ok(
      Plano(
        acao: Acao.roteiro,
        texto: [
          if (paradas.every((p) => foraDoPedido.contains(p.ponto.id)))
            tr(
              "I didn't find exactly what you asked for, but here is another "
                  'option.',
              'Não achei exatamente o que você pediu, mas há outra opção.',
            )
          else if (falaDeOutro(
            montagem.texto,
            candidatos.expand((l) => l),
            paradas.map((p) => p.ponto),
          ))
            tr('Here is your itinerary.', 'Aqui está o seu roteiro.')
          else
            montagem.texto,
          if (entendido.etapas.any((e) => e.tipo == TipoEtapa.outro)) naoSei,
        ].join(' '),
        paradas: paradas,
        volta: await _ir(
          paradas.last.ponto.local,
          pedido.centro,
          paradas.last.saida,
          transporte,
          saindo: true,
        ),
        aprendidos: aprendidos,
        transporte: aprendeuTransporte,
      ),
    );
  }

  Future<List<ParadaPlanejada>> _agendar(
    PedidoDePlano pedido,
    List<Etapa> etapas,
    List<List<Candidato>> candidatos,
    List<Escolha> escolhas,
    Transporte transporte,
  ) async {
    final paradas = <ParadaPlanejada>[];
    final usados = <String>{};
    for (final (i, etapa) in etapas.indexed) {
      final escolha = escolhas.where((e) => e.etapa == i).firstOrNull;
      var opcoes = depoisDeEscolher(
        candidatos[i],
        lugarMantido(candidatos[i], etapa)?.ponto.id ?? escolha?.id,
        usados,
      );
      final perto = await _pertoDaAnterior(
        pedido,
        etapa,
        paradas.lastOrNull?.ponto.local,
        opcoes,
      );
      opcoes = [...perto.where((c) => !usados.contains(c.ponto.id)), ...opcoes];
      for (final c in opcoes.take(_tentativasPorEtapa)) {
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
            motivo: _foraDoPedido(c, etapa)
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
    List<Candidato> opcoes,
  ) async {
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
          soLgbt: pediuLgbt(pedido),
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

  /// O modelo às vezes elogia um lugar que não tem o que foi pedido: aqui quem
  /// fala é o código.
  static bool _foraDoPedido(Candidato c, Etapa etapa) =>
      !c.combina && etapa.palavras.isNotEmpty;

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
    final naHora = await _ir(de, para, ate, transporte, saindo: false);
    return naHora == null || naHora.saida.isBefore(aPartirDe)
        ? _ir(de, para, aPartirDe, transporte, saindo: true)
        : naHora;
  }

  Future<Trajeto?> _ir(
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
