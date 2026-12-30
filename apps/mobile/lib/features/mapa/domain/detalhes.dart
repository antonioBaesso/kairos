import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';

/// O que o lugar oferece. A falta de uma não quer dizer que ele não a tenha: a
/// fonte pode só não informar.
enum Comodidade {
  gratis('gratis', 'Free entry', 'Entrada grátis'),
  acessivel('acessivel', 'Wheelchair accessible', 'Acessível a cadeirantes'),
  arLivre('ar_livre', 'Outdoor seating', 'Mesas ao ar livre'),
  wifi('wifi', 'Wi-Fi', 'Wi-Fi'),
  vegetariano('vegetariano', 'Vegetarian options', 'Opções vegetarianas'),
  vegano('vegano', 'Vegan options', 'Opções veganas'),
  reserva('reserva', 'Takes reservations', 'Aceita reserva'),
  paraViagem('para_viagem', 'Takeaway', 'Para viagem'),
  entrega('entrega', 'Delivery', 'Entrega');

  const Comodidade(this.codigo, this._ingles, this._portugues);

  /// Como a API a chama.
  final String codigo;
  final String _ingles;
  final String _portugues;

  String get nome => tr(_ingles, _portugues);

  static Comodidade? ler(Object? codigo) =>
      values.firstWhereOrNull((c) => c.codigo == codigo);
}

/// Começo do artigo da Wikipédia e a página dele, que a licença pede.
typedef Resumo = ({String texto, Uri pagina});

/// O que ajuda a decidir a visita. O que nenhuma fonte informa fica vazio, e a
/// tela não mostra.
final class Detalhes {
  const Detalhes({
    this.resumo,
    this.telefone,
    this.instagram,
    this.comodidades = const [],
  });

  final Resumo? resumo;
  final String? telefone;

  /// Só o nome do perfil, sem "@".
  final String? instagram;
  final List<Comodidade> comodidades;

  @override
  bool operator ==(Object other) =>
      other is Detalhes &&
      other.resumo == resumo &&
      other.telefone == telefone &&
      other.instagram == instagram &&
      const ListEquality<Comodidade>().equals(other.comodidades, comodidades);

  @override
  int get hashCode =>
      Object.hash(resumo, telefone, instagram, Object.hashAll(comodidades));
}
