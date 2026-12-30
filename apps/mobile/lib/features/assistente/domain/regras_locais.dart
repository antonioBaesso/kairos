import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/agenda.dart';
import 'package:kairos/features/mapa/domain/consulta_lugares.dart';
import 'package:kairos/features/mapa/domain/horario.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

import 'assistente.dart';
import 'perfil.dart';
import 'tema.dart';

/// Modo básico: escolhe por gosto, categoria, horário, programação e distância.
final class RegrasLocais implements Assistente {
  const RegrasLocais();

  static const _maximo = 3;

  /// Até quando o que ainda vai começar vem antes do que já está aberto.
  static const _logo = Duration(hours: 2);

  @override
  Future<Result<Resposta>> responder(String mensagem, Contexto c) async =>
      Ok(sugerir(mensagem, c));

  static Resposta sugerir(String mensagem, Contexto c) {
    if (pedeForaDoMapa(mensagem)) {
      return Resposta(
        texto: tr(
          "I'm in basic mode and can't search for saunas or LGBT places right "
              'now. Try again later.',
          'Estou no modo básico e não consigo procurar saunas nem lugares '
              'LGBT agora. Tente mais tarde.',
        ),
        basica: true,
      );
    }
    if (c.lugares.isEmpty) {
      return Resposta(
        texto: tr(
          'No places loaded around here yet.',
          'Ainda não há lugares carregados por aqui.',
        ),
        basica: true,
      );
    }
    final (momento, quando) = _momento(mensagem, c.agora);
    final categorias = categoriasCitadas(semRecusas(mensagem));
    final todas =
        [
          for (final l in c.lugares)
            if (categorias.isEmpty || categorias.contains(l.categoria))
              if ((
                    _avaliar(l, momento, quando, c.agora),
                    // Quem pede um bar quer um bar, goste ou não
                    c.perfil.com(l) ??
                        (categorias.isEmpty ? null : (nota: 0.0, motivo: null)),
                  )
                  case (final avaliacao?, final gosto?))
                (
                  lugar: l,
                  nota: avaliacao.$1 + gosto.nota,
                  combina: gosto.nota >= Perfil.minimo,
                  motivo: gosto.nota >= Perfil.minimo
                      ? '${gosto.motivo}. ${avaliacao.$2}'
                      : avaliacao.$2,
                  metros: c.centro.distanciaAte(l.local),
                ),
        ].sorted((a, b) {
          final porNota = b.nota.compareTo(a.nota);
          return porNota != 0 ? porNota : a.metros.compareTo(b.metros);
        });

    final doPerfil = [
      for (final o in todas)
        if (o.combina) o,
    ];
    // Sem um pedido claro, nada fora do perfil entra só para completar
    final opcoes = categorias.isEmpty && doPerfil.isNotEmpty ? doPerfil : todas;

    final procurado = categorias.isEmpty
        ? tr('place', 'lugar')
        : categorias.map((c) => c.nome.toLowerCase()).join(tr(' or ', ' ou '));
    if (opcoes.isEmpty) {
      final fechados = _proximosAAbrir(c, categorias, momento);
      return Resposta(
        basica: true,
        texto: tr(
          'I couldn\'t find any $procurado open $quando around here.${fechados.isEmpty ? '' : ' See when they open:'}',
          'Não encontrei $procurado aberto $quando por aqui.'
              '${fechados.isEmpty ? '' : ' Veja quando abre:'}',
        ),
        sugestoes: fechados,
      );
    }
    return Resposta(
      basica: true,
      texto: doPerfil.isEmpty && categorias.isEmpty && !c.perfil.semGostos
          ? tr(
              'I found nothing your style around here right now. Other options:',
              'Não achei nada do seu gosto por aqui agora. Outras opções:',
            )
          : doPerfil.isEmpty
          ? tr(
              'Based on opening hours and distance, check these out:',
              'Pelo horário e pela distância, veja estas opções:',
            )
          : tr(
              'Based on your taste, opening hours and distance, check these out:',
              'Pelo seu gosto, pelo horário e pela distância, veja estas '
                  'opções:',
            ),
      sugestoes: [
        for (final o in opcoes.take(_maximo)) Sugestao(o.lugar, o.motivo),
      ],
    );
  }

  static List<Sugestao> _proximosAAbrir(
    Contexto c,
    Set<Categoria> categorias,
    DateTime em,
  ) {
    final fechados =
        [
          for (final l in c.lugares)
            if (categorias.isEmpty
                ? c.perfil.com(l) != null
                : categorias.contains(l.categoria))
              if (l.horario?.situacaoEm(em) case Fechado(:final abreEm?))
                (lugar: l, abreEm: abreEm),
        ].sorted((a, b) {
          final porHora = a.abreEm.compareTo(b.abreEm);
          return porHora != 0
              ? porHora
              : c.centro
                    .distanciaAte(a.lugar.local)
                    .compareTo(c.centro.distanciaAte(b.lugar.local));
        });
    return [
      for (final (:lugar, :abreEm) in fechados.take(_maximo))
        Sugestao(
          lugar,
          tr(
            'Opens ${quandoComeca(abreEm, c.agora, lugar.fusoMinutos)}.',
            'Abre ${quandoComeca(abreEm, c.agora, lugar.fusoMinutos)}.',
          ),
        ),
    ];
  }

  /// Quem pergunta de dia sobre a noite quer saber como estará às 20h.
  static (DateTime, String) _momento(String mensagem, DateTime agora) {
    final local = agora.toLocal();
    final pedeNoite = falaDaNoite(mensagem);
    return pedeNoite && local.hour >= 5 && local.hour < 18
        ? (
            DateTime(local.year, local.month, local.day, 20),
            tr('tonight', 'hoje à noite'),
          )
        : (agora, tr('now', 'agora'));
  }

  /// Quanto maior a nota, melhor. Nulo para o que está fechado.
  static (int, String)? _avaliar(
    PontoInteresse l,
    DateTime em,
    String quando,
    DateTime agora,
  ) {
    final situacao = l.horario?.situacaoEm(em);
    if (situacao is Fechado) return null;
    return switch (OQueFazer.em(l, em)) {
      Acontecendo(:final programacao) => (
        3,
        tr(
          '"${programacao.titulo}" is on $quando.',
          '"${programacao.titulo}" acontece $quando.',
        ),
      ),
      EmBreve(:final programacao) => (
        programacao.inicio.difference(em) <= _logo ? 2 : 1,
        tr(
          '"${programacao.titulo}" starts ${quandoComeca(programacao.inicio, agora, l.fusoMinutos)}.',
          '"${programacao.titulo}" começa '
              '${quandoComeca(programacao.inicio, agora, l.fusoMinutos)}.',
        ),
      ),
      SemProgramacao() =>
        situacao is Aberto
            ? (1, tr('Open $quando.', 'Está aberto $quando.'))
            : (
                0,
                tr(
                  'Close to you. Opening hours not provided.',
                  'Fica por perto. O horário não foi informado.',
                ),
              ),
    };
  }
}
