import 'dart:math' as math;

import 'regras_das_etapas.dart';

/// Do que o lugar trata, mais fino que a categoria: "teatro", "museu" ou a
/// cozinha, como "japanese". O app compara com os gostos da pessoa.
List<String> temasOsm(Map<String, Object?> marcas) => {
  ?_porTipo[marcas['amenity']],
  ?_porTurismo[marcas['tourism']],
  for (final c in '${marcas['cuisine'] ?? ''}'.toLowerCase().split(';'))
    if (_cozinha.hasMatch(c.trim())) c.trim(),
}.take(_maximo).toList();

const _maximo = 6;

/// Qualquer pessoa edita o mapa: só passa o que parece um valor de marca.
final _cozinha = RegExp(r'^[a-z_]{3,30}$');

const _porTipo = {'theatre': 'teatro', 'arts_centre': 'arte'};

const _porTurismo = {
  'museum': 'museu',
  'gallery': 'arte',
  'viewpoint': 'mirante',
  'attraction': 'atracao',
};

/// De 0 a 5: ter artigo na Wikipédia vale 1, e cada língua em que o mapa traz o
/// nome, mais 1. Não é nota de qualidade, que a fonte não tem.
int famaOsm(Map<String, Object?> marcas) =>
    marcas['wikipedia'] == null ? 0 : math.min(1 + fama(marcas), 5);
