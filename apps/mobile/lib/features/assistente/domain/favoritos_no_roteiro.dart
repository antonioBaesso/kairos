import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/texto.dart';

/// O que os favoritos fizeram num pedido de roteiro. Os nomes são os da API.
enum SobreFavoritos {
  /// Há um que cabe: é preciso perguntar antes de montar.
  perguntar,

  /// A pessoa quer usá-los, e nenhum cabe.
  nenhum,

  /// O roteiro tem pelo menos um.
  usados,

  /// Ficaram de fora porque a pessoa pediu.
  fora;

  /// A resposta da pessoa que vale para o roteiro.
  bool? get resposta => switch (this) {
    usados => true,
    fora => false,
    perguntar || nenhum => null,
  };
}

String get perguntaDosFavoritos => tr(
  'Want to use your favorites in this itinerary?',
  'Quer usar seus favoritos neste roteiro?',
);

/// Por que nenhum favorito entrou. [noHorario] diz que há um por perto.
String nenhumFavorito({required bool noHorario}) => noHorario
    ? tr(
        'None of your favorites fits the times of this itinerary: they will be closed or too far to reach in time.',
        'Nenhum favorito seu cabe nos horários deste roteiro: estarão '
            'fechados ou não dá para chegar a tempo.',
      )
    : tr(
        'None of your favorites matches the kinds of place and the distance of this itinerary.',
        'Nenhum favorito seu combina com os tipos de lugar e a distância '
            'deste roteiro.',
      );

/// "Use meus favoritos" é verdadeiro; "sem favoritos", falso. Nulo se a
/// pessoa não disse: "meu bar favorito" não fala da lista.
bool? querFavoritos(String mensagem) {
  final texto = simplificar(mensagem);
  return _recusa.hasMatch(texto)
      ? false
      : _pede.hasMatch(texto)
      ? true
      : null;
}

const _lista = r'\b(?:favoritos|favou?rites)\b';

final _recusa = RegExp(
  r"\b(?:sem|nao(?! esque)|nem|menos|exceto|evit\w*|without|don.?t(?! forget)|"
  r'do not(?! forget)|not|no|except|avoid\w*)\b'
  // "Sem bar e com meus favoritos" recusa outra coisa
  '(?:(?!\\b(?:com|e|mas|with|and|but)\\b)[^.,;!?]){0,25}$_lista',
);

final _pede = RegExp(
  r'\b(?:us[aeo]\w*|com|inclu\w*|quero|esque\w*|with|using|want|forget)\b'
  '[^.,;!?]{0,20}\\b(?:meus|os|my|the) $_lista',
);
