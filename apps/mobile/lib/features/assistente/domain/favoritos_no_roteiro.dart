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
  // "Não quero ficar sem meus favoritos"
  if (_naoSem.hasMatch(texto)) return true;
  if (_recusa.hasMatch(texto)) return false;
  return _pede.hasMatch(texto) ? true : null;
}

/// A lista, com o que pode vir logo antes dela: o verbo ou a negação tem de
/// estar colado aqui, e não em outra parte da frase.
const _lista =
    r'\s+(?:(?:os|de|dos|meus|nos|nenhum|alguns|todos|so|lugares|usar|usando|'
    r'incluir|the|my|any|all|some|of|only|use|using|include|including)\s+)*'
    r'(?:favoritos|favou?rites|favou?rite (?:places|spots))\b';

const _sem = r'\b(?:sem|without)';

final _naoSem = RegExp(
  "\\b(?:nao|nunca|don.?t|do not|not|never)\\b[^.,;!?]*$_sem$_lista",
);

final _recusa = RegExp(
  "(?:$_sem|\\b(?:nem|menos|exceto|evit\\w*|no|except|avoid\\w*|"
  r'nao (?:(?:quero|queria|precisa|vou|e para|e pra) )?'
  r'(?:us[aeo]\w*|inclu\w*|coloqu\w*|colocar|ponha|bote|quero|queria)|'
  r"(?:don.?t|do not|not|never) (?:want to |want you to )?"
  '(?:us(?:e|ing)|includ(?:e|ing)|add|want|pick)))$_lista',
);

final _pede = RegExp(
  r'\b(?:us[aeo]\w*|com|inclu\w*|quero|queria|esque\w*|with|using|want|forget)'
  '$_lista',
);
