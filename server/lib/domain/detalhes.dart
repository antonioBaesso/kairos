import 'package:collection/collection.dart';

import '../core/idioma.dart';

/// Trecho de um artigo e o endereço dele, que a licença pede para mostrar.
typedef Resumo = ({String texto, String pagina});

/// O que ajuda a decidir a visita, além do essencial. Tudo é opcional: o que
/// nenhuma fonte informa fica vazio.
final class Detalhes {
  const Detalhes({
    this.telefone,
    this.instagram,
    this.comodidades = const [],
    this.resumos = const {},
  });

  final String? telefone;

  /// Só o nome do perfil, sem "@".
  final String? instagram;

  /// Códigos como `wifi` e `acessivel`, listados em `docs/API.md`.
  final List<String> comodidades;

  /// O que a Wikipédia diz, em cada língua em que há artigo.
  final Map<Idioma, Resumo> resumos;

  /// Estes, com [outros] no que faltar.
  Detalhes completadosPor(Detalhes outros) => Detalhes(
    telefone: telefone ?? outros.telefone,
    instagram: instagram ?? outros.instagram,
    comodidades: comodidades.isEmpty ? outros.comodidades : comodidades,
    resumos: resumos.isEmpty ? outros.resumos : resumos,
  );

  @override
  bool operator ==(Object other) =>
      other is Detalhes &&
      other.telefone == telefone &&
      other.instagram == instagram &&
      const ListEquality<String>().equals(other.comodidades, comodidades) &&
      const MapEquality<Idioma, Resumo>().equals(other.resumos, resumos);

  @override
  int get hashCode => Object.hash(
    telefone,
    instagram,
    Object.hashAll(comodidades),
    const MapEquality<Idioma, Resumo>().hash(resumos),
  );
}
