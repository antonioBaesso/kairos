import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';

import 'coordenada.dart';
import 'detalhes.dart';
import 'horario.dart';

enum Categoria {
  balada('Nightclub', 'Balada'),
  bar('Bar', 'Bar'),
  restaurante('Restaurant', 'Restaurante'),
  cinema('Cinema', 'Cinema'),
  turismo('Attraction', 'Ponto turístico');

  const Categoria(this._ingles, this._portugues);

  final String _ingles;
  final String _portugues;

  String get nome => tr(_ingles, _portugues);
}

/// Evento ou sessão com hora marcada, informado pela fonte.
final class Programacao {
  const Programacao({
    required this.titulo,
    required this.descricao,
    required this.inicio,
    this.fim,
  });

  final String titulo;

  /// Pode ser vazia.
  final String descricao;
  final DateTime inicio;

  /// Nulo quando a fonte não informa.
  final DateTime? fim;

  /// Sem saber quando termina, não dá para dizer que ainda acontece.
  bool aconteceEm(DateTime agora) => switch (fim) {
    null => false,
    final fim => !agora.isBefore(inicio) && agora.isBefore(fim),
  };

  @override
  bool operator ==(Object other) =>
      other is Programacao &&
      other.titulo == titulo &&
      other.descricao == descricao &&
      other.inicio == inicio &&
      other.fim == fim;

  @override
  int get hashCode => Object.hash(titulo, descricao, inicio, fim);
}

/// O que a licença da foto pede para mostrar junto dela.
final class CreditoFoto {
  const CreditoFoto({
    required this.autor,
    required this.licenca,
    required this.pagina,
  });

  /// Nulo só em foto de domínio público.
  final String? autor;
  final String licenca;

  /// Onde a foto foi publicada.
  final Uri pagina;

  @override
  bool operator ==(Object other) =>
      other is CreditoFoto &&
      other.autor == autor &&
      other.licenca == licenca &&
      other.pagina == pagina;

  @override
  int get hashCode => Object.hash(autor, licenca, pagina);
}

final class PontoInteresse {
  const PontoInteresse({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.local,
    this.endereco,
    this.foto,
    this.creditoFoto,
    this.site,
    this.horario,
    this._fusoMinutos,
    this.programacao = const [],
    this.temas = const [],
    this.fama = 0,
    this.detalhes = const Detalhes(),
    this.adulto = false,
  });

  final String id;
  final String nome;
  final Categoria categoria;
  final Coordenada local;

  /// Nulos quando a fonte não informa. A tela diz isso, nunca deduz.
  final String? endereco;
  final Uri? foto;
  final CreditoFoto? creditoFoto;

  /// Endereço web do próprio lugar.
  final Uri? site;
  final Horario? horario;
  final int? _fusoMinutos;
  final List<Programacao> programacao;

  /// Mais fino que a categoria: "teatro" ou "japanese". Vazio quando a fonte
  /// não informa.
  final List<String> temas;

  /// De 0, pouco conhecido, a 5, famoso no mundo todo.
  final int fama;
  final Detalhes detalhes;

  /// Lugar de conteúdo sexual, que só aparece para quem pedir.
  final bool adulto;

  /// Diferença para UTC no lugar, em minutos. Nulo quando não é conhecida.
  int? get fusoMinutos => _fusoMinutos ?? horario?.fusoMinutos;

  @override
  bool operator ==(Object other) =>
      other is PontoInteresse &&
      other.id == id &&
      other.nome == nome &&
      other.categoria == categoria &&
      other.local == local &&
      other.endereco == endereco &&
      other.foto == foto &&
      other.creditoFoto == creditoFoto &&
      other.site == site &&
      other.horario == horario &&
      other.fusoMinutos == fusoMinutos &&
      other.adulto == adulto &&
      other.fama == fama &&
      other.detalhes == detalhes &&
      const ListEquality<String>().equals(other.temas, temas) &&
      const ListEquality<Programacao>().equals(other.programacao, programacao);

  @override
  int get hashCode => Object.hash(
    id,
    nome,
    categoria,
    local,
    endereco,
    foto,
    creditoFoto,
    site,
    horario,
    fusoMinutos,
    adulto,
    fama,
    detalhes,
    Object.hashAll(temas),
    Object.hashAll(programacao),
  );
}
