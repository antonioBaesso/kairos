import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';

import '../domain/viagem.dart';

export 'package:kairos/core/dia.dart' show diaEscrito;

String periodoEscrito(Viagem v) => v.inicio == v.fim
    ? diaEscrito(v.inicio)
    : '${diaEscrito(v.inicio)} ${tr('to', 'a')} ${diaEscrito(v.fim)}';

String quantosLugares(int n) => switch (n) {
  0 => tr('no saved places', 'nenhum lugar guardado'),
  1 => tr('1 saved place', '1 lugar guardado'),
  _ => tr('$n saved places', '$n lugares guardados'),
};
