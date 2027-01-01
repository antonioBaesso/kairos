import '../core/idioma.dart';
import '../core/result.dart';
import '../domain/planejador.dart';
import '../domain/ponto.dart';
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

    final favoritos = pedido.favoritos;
    // Quem ajusta um roteiro já respondeu quando ele foi montado
    final ajuste = pedido.temRoteiro && etapas.any((e) => e.manter != null);
    final usar = favoritos.usar ?? (ajuste ? favoritos.antes : null);
    final soLgbt = pedido.pediuLgbt;
    final bool escondidos;
    final List<List<Candidato>> achados;
    final List<List<Candidato>> candidatos;
    switch (await busca.buscar(pedido.centro, etapas)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(:final valor):
        achados = valor;
        candidatos = [
          for (final (i, etapa) in etapas.indexed)
            antesDeEscolher(
              valor[i],
              etapa,
              adultos: pedido.adultos,
              soLgbt: soLgbt,
              favoritos: favoritos.ids,
              usarFavoritos: usar,
            ),
        ];
        escondidos =
            !pedido.adultos && valor.any((l) => l.any((c) => c.ponto.adulto));
    }
    if (usar == null && !ajuste) {
      final cabe = etapas.indexed.any(
        (e) => favoritosEntre(
          antesDeEscolher(
            achados[e.$1],
            e.$2,
            adultos: pedido.adultos,
            soLgbt: soLgbt,
            favoritos: favoritos.ids,
            usarFavoritos: true,
          ),
          favoritos.ids,
        ).isNotEmpty,
      );
      if (cabe) return Ok(_perguntar);
    }
    bool temFavorito(Iterable<Ponto> pontos) =>
        pontos.any((p) => favoritos.ids.contains(p.id));
    Plano semFavorito() => _semFavorito(
      noHorario: achados.any(
        (l) => favoritosEntre(
          l.where((c) => pedido.adultos || !c.ponto.adulto),
          favoritos.ids,
        ).isNotEmpty,
      ),
    );
    if ((usar ?? false) &&
        !temFavorito(candidatos.expand((l) => l).map((c) => c.ponto))) {
      return Ok(semFavorito());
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
    switch (await planejador.montar(pedido, etapas, [
      for (final l in candidatos)
        // Entre favoritos, o modelo escolhe só favoritos
        switch ((usar ?? false)
            ? favoritosEntre(l, favoritos.ids)
            : const <Candidato>[]) {
          [] => l,
          final so => so,
        },
    ])) {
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
      usarFavoritos: usar,
    );
    if ((usar ?? false) && !temFavorito(paradas.map((p) => p.ponto))) {
      return Ok(semFavorito());
    }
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
        favoritos: switch (usar) {
          null => null,
          true => SobreFavoritos.usados,
          false => SobreFavoritos.fora,
        },
      ),
    );
  }

  /// Sem o que se aprendeu: o pedido volta inteiro com a resposta da pessoa.
  static Plano get _perguntar => Plano(
    acao: Acao.pergunta,
    texto: tr(
      'Want to use your favorites in this itinerary?',
      'Quer usar seus favoritos neste roteiro?',
    ),
    favoritos: SobreFavoritos.perguntar,
  );

  static Plano _semFavorito({required bool noHorario}) => Plano(
    acao: Acao.pergunta,
    texto: noHorario
        ? tr(
            'None of your favorites fits the times of this itinerary: they '
                'will be closed or too far to reach in time.',
            'Nenhum favorito seu cabe nos horários deste roteiro: estarão '
                'fechados ou não dá para chegar a tempo.',
          )
        : tr(
            'None of your favorites matches the kinds of place and the '
                'distance of this itinerary.',
            'Nenhum favorito seu combina com os tipos de lugar e a distância '
                'deste roteiro.',
          ),
    favoritos: SobreFavoritos.nenhum,
  );
}
