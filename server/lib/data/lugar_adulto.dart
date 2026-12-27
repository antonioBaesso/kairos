import '../core/texto.dart';

/// Casas de strip e de swing.
const casasAdultas = ['stripclub', 'swingerclub'];

/// Verdadeiro para lugar de conteúdo sexual, pelo tipo ou, sem ele, pelo nome.
///
/// Idade mínima sozinha não basta: bares e casas de show comuns também a têm.
bool lugarAdulto(Map<String, Object?> marcas) {
  final tipo = marcas['amenity'];
  if (casasAdultas.contains(tipo)) return true;
  final nome = marcas['name'];
  final palavras = nome is String
      ? simplificar(nome).split(' ').toSet()
      : const <String>{};
  if (tipo == 'cinema') {
    final idade = int.tryParse('${marcas['min_age']}') ?? 0;
    return idade >= 18 ||
        const ['erotic', 'adult'].contains(marcas['cinema']) ||
        palavras.any({..._palavras, 'hot'}.contains);
  }
  return const ['bar', 'pub', 'nightclub'].contains(tipo) &&
      palavras.any(_palavras.contains);
}

const _palavras = {
  'sex',
  'sexy',
  'sexo',
  'strip',
  'striptease',
  'stripclub',
  'erotic',
  'erotico',
  'erotica',
  'porno',
  'porn',
};
