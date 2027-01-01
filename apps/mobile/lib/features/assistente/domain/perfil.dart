import 'dart:math' as math;

import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'plano.dart';
import 'tema.dart';

/// Quanto um lugar combina com a pessoa, e por quê.
typedef Afinidade = ({double nota, String? motivo});

/// O que cada ponto de fama soma à nota: entre os que combinam com a pessoa,
/// o conhecido vem antes, mesmo mais longe.
const pesoDaFama = 0.6;

/// Do que a pessoa gosta, deduzido da memória: o que ela contou e o que
/// costuma escolher.
final class Perfil {
  const Perfil._(this._ditos, this._habitos, this._recusados, this._termos);

  static const vazio = Perfil._({}, {}, {}, []);

  factory Perfil.de(Memoria memoria) {
    final ditos = <Tema>{};
    final recusados = <Tema>{};
    final termos = <_Termo>[];
    // Do mais antigo ao mais novo: quem mudou de ideia vale como está agora
    for (final gosto in memoria.gostos) {
      for (final (:texto, :gosta) in trechosDe(gosto)) {
        final temas = Tema.citadosEm(texto);
        final resto = _palavrasProprias(texto);
        if (gosta) {
          ditos.addAll(temas);
          recusados.removeAll(temas);
        } else {
          // "Não gosta de filme de terror" não recusa todo o cinema
          final todo = {
            for (final t in temas)
              if (t.cozinha || resto.isEmpty) t,
          };
          recusados.addAll(todo);
          ditos.removeAll(todo);
        }
        for (final p in resto) {
          termos
            ..removeWhere((t) => t.palavra == p)
            ..add((palavra: p, gosta: gosta));
        }
      }
    }
    return Perfil._(
      ditos,
      {
        for (final MapEntry(key: tema, value: pontos)
            in memoria.escolhas.entries)
          if (!recusados.contains(tema)) tema: math.min(pontos / 3, 2),
      },
      recusados,
      termos,
    );
  }

  final Set<Tema> _ditos;

  /// De 0 a 2: a escolha pesa menos que o que a pessoa disse.
  final Map<Tema, double> _habitos;
  final Set<Tema> _recusados;
  final List<_Termo> _termos;

  static const _dito = 3.0;
  static const _termo = 4.0;
  static const _vizinho = 0.4;

  /// A partir desta nota, o lugar é do perfil. Um toque só não basta.
  static const minimo = 1.0;

  /// Nada que sirva para sugerir. Só recusas ainda não dizem do que ela gosta.
  bool get semGostos =>
      _ditos.isEmpty &&
      !_termos.any((t) => t.gosta) &&
      !_habitos.values.any((peso) => peso >= minimo);

  /// A pessoa disse que não gosta disso. Vale também para lugar adulto.
  bool recusa(PontoInteresse lugar) {
    final escrito = _escrito(lugar);
    return Tema.doLugar(lugar).any(_recusados.contains) ||
        _termos.any((t) => !t.gosta && _cita(escrito, t));
  }

  static String _escrito(PontoInteresse lugar) => simplificar(
    [
      lugar.nome,
      ...lugar.temas,
      for (final p in lugar.programacao) p.titulo,
    ].join(' '),
  );

  static bool _cita(String escrito, _Termo t) =>
      RegExp('\\b${RegExp.escape(t.palavra)}\\b').hasMatch(escrito);

  /// Nula quando a pessoa disse que não gosta disso. Lugar adulto também: gostar
  /// de cinema não é gostar desse, e só um pedido o traz.
  Afinidade? com(PontoInteresse lugar) {
    final temas = Tema.doLugar(lugar);
    if (lugar.adulto || temas.any(_recusados.contains)) return null;
    final escrito = _escrito(lugar);
    Afinidade melhor = (nota: 0, motivo: null);
    void tentar(double nota, String motivo) {
      if (nota > melhor.nota) melhor = (nota: nota, motivo: motivo);
    }

    for (final t in _termos) {
      if (!_cita(escrito, t)) continue;
      if (!t.gosta) return null;
      // Sem repetir a frase: ela pode ser íntima, e isto aparece no mapa
      tentar(_termo, tr('Matches your taste', 'Combina com o que você contou'));
    }
    for (final t in temas) {
      if (_ditos.contains(t)) {
        tentar(
          _dito + (_habitos[t] ?? 0) / 2,
          tr('You like ${t.nome}', 'Gosta de ${t.nome}'),
        );
      } else if (_habitos[t] case final peso?) {
        tentar(peso, tr('Your usual: ${t.nome}', 'Costuma escolher ${t.nome}'));
      }
      for (final v in t.vizinhos) {
        tentar(
          _vizinho * (_ditos.contains(v) ? _dito : _habitos[v] ?? 0),
          tr('Similar to ${v.nome}', 'Combina com seu gosto por ${v.nome}'),
        );
      }
    }
    return melhor;
  }

  /// Palavras do gosto que não são de nenhum tema: "trilha", "jazz".
  static List<String> _palavrasProprias(String texto) {
    var resto = texto;
    for (final t in Tema.values) {
      // A cozinha também vale pelo nome: nem todo lugar de sushi a informa
      if (!t.cozinha) resto = resto.replaceAll(t.palavras, ' ');
    }
    return [
      for (final p in resto.split(RegExp('[^a-z0-9]+')))
        if (p.length >= 3 && !_comuns.contains(p)) p,
    ];
  }
}

typedef _Termo = ({String palavra, bool gosta});

/// Aparecem nos gostos sem dizer do que a pessoa gosta.
final _comuns =
    ('gosta gosto curte curto ama amo adora adoro prefere prefiro odeia odeio '
            'detesta detesto evita nao nem muito mais bem sempre lugar lugares '
            'coisa coisas com sem para por dos das nos nas uma uns umas que '
            'ele ela seu sua noite dia tarde manha hoje sair passear passeio '
            'passeios bom boa bons boas novo nova novos novas casa rua cidade '
            'centro ver ouvir fazer visitar assistir comida musica tipo todo '
            'toda frequentar frequenta vai vou nunca menos exceto tudo ambiente '
            'likes like loves love enjoys enjoy prefers prefer hates hate '
            'dislikes dislike avoids avoid does doesn don not really very '
            'always often the and for with without place places thing things '
            'going out night day city good new nice food music watching '
            'visiting listening goes never except everything but')
        .split(' ')
        .toSet();
