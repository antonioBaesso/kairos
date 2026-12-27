import 'package:kairos/core/idioma.dart';

import 'package:kairos/features/mapa/domain/quando.dart';

import '../domain/viagem.dart';

/// "28/12/2026" ou, em inglês, "Dec 28, 2026".
String diaEscrito(Dia d) => tr(
  '${mesEmIngles(d.mes)} ${d.dia}, ${d.ano}',
  '${_dois(d.dia)}/${_dois(d.mes)}/${d.ano}',
);

String periodoEscrito(Viagem v) => v.inicio == v.fim
    ? diaEscrito(v.inicio)
    : '${diaEscrito(v.inicio)} ${tr('to', 'a')} ${diaEscrito(v.fim)}';

String quantosLugares(int n) => switch (n) {
  0 => tr('no saved places', 'nenhum lugar guardado'),
  1 => tr('1 saved place', '1 lugar guardado'),
  _ => tr('$n saved places', '$n lugares guardados'),
};

String _dois(int n) => '$n'.padLeft(2, '0');
