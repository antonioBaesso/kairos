import '../core/idioma.dart';
import '../core/result.dart';
import '../domain/planejador.dart';
import 'agenda.dart';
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

    final soLgbt = pedido.pediuLgbt;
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
    final agenda = Agenda(busca: busca, trajetos: trajetos);
    final paradas = await agenda(
      pedido,
      etapas,
      candidatos,
      montagem.escolhas,
      transporte,
    );
    if (paradas.isEmpty) return Ok(falar(Acao.conversa, nada));
    final semOPedido = {
      for (final (i, l) in candidatos.indexed)
        for (final c in l)
          if (foraDoPedido(c, etapas[i])) c.ponto.id,
    };
    return Ok(
      Plano(
        acao: Acao.roteiro,
        texto: [
          if (paradas.every((p) => semOPedido.contains(p.ponto.id)))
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
        volta: await agenda.ir(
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
}
