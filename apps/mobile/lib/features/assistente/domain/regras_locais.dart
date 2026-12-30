import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/texto.dart';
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
    final pedido = _Pedido.ler(mensagem);
    final todas =
        [
          for (final l in c.lugares)
            if (pedido.aceita(l))
              if ((
                    _avaliar(l, momento, quando, c.agora),
                    // Quem pede um bar quer um bar, goste ou não
                    c.perfil.com(l) ??
                        (pedido.aberto ? null : (nota: 0.0, motivo: null)),
                  )
                  case (final avaliacao?, final gosto?))
                (
                  lugar: l,
                  nota: avaliacao.$1 + gosto.nota + l.fama * pesoDaFama,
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
    final opcoes = pedido.aberto && doPerfil.isNotEmpty ? doPerfil : todas;

    final procurado = pedido.nome;
    if (opcoes.isEmpty) {
      final fechados = _proximosAAbrir(c, pedido, momento);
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
      texto: doPerfil.isEmpty && pedido.aberto && !c.perfil.semGostos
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
        for (final o in _variar(opcoes, (o) => o.lugar).take(_maximo))
          Sugestao(o.lugar, o.motivo),
      ],
    );
  }

  /// Um de cada tipo por vez, na ordem em que vieram: quem gosta de teatro e
  /// cinema vê os dois, e não três cinemas.
  static Iterable<T> _variar<T>(
    List<T> opcoes,
    PontoInteresse Function(T) lugar,
  ) {
    final vezes = <String, int>{};
    String tipo(PontoInteresse l) =>
        l.temas.contains(Tema.teatro.codigo) ? 'teatro' : l.categoria.name;
    final rodadas = {
      for (final o in opcoes)
        o: vezes.update(tipo(lugar(o)), (n) => n + 1, ifAbsent: () => 0),
    };
    // `sortedBy` é estável: dentro da rodada, vale a ordem da nota
    return opcoes.sortedBy<num>((o) => rodadas[o]!);
  }

  static List<Sugestao> _proximosAAbrir(
    Contexto c,
    _Pedido pedido,
    DateTime em,
  ) {
    final fechados =
        [
          for (final l in c.lugares)
            if (pedido.aceita(l) && (!pedido.aberto || c.perfil.com(l) != null))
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

/// Que lugares a mensagem pede.
final class _Pedido {
  const _Pedido(this._categorias, this._temas);

  factory _Pedido.ler(String mensagem) {
    // "Adoro teatro e cinema" conta um gosto: quem escolhe é o perfil
    if (dizGosto(mensagem)) return const _Pedido({}, {});
    final texto = semRecusas(mensagem);
    final temas = Tema.citadosEm(simplificar(texto)).difference(_soCategoria);
    final categorias = categoriasCitadas(texto);
    return _Pedido(
      // "Comida japonesa" não é qualquer restaurante
      temas.any((t) => t.cozinha)
          ? categorias.difference({Categoria.restaurante})
          : categorias,
      temas,
    );
  }

  final Set<Categoria> _categorias;

  /// Os que a categoria não distingue, como teatro.
  final Set<Tema> _temas;

  static const _soCategoria = {
    Tema.balada,
    Tema.bar,
    Tema.restaurante,
    Tema.cinema,
    Tema.atracao,
  };

  /// Não diz o que procura.
  bool get aberto => _categorias.isEmpty && _temas.isEmpty;

  bool aceita(PontoInteresse l) =>
      aberto ||
      _categorias.contains(l.categoria) ||
      Tema.doLugar(l).any(_temas.contains);

  String get nome => aberto
      ? tr('place', 'lugar')
      : [
          for (final c in _categorias) c.nome.toLowerCase(),
          for (final t in _temas) t.nome,
        ].join(tr(' or ', ' ou '));
}
