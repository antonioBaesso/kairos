import '../domain/viagem.dart';

/// "28/12/2026"
String diaEscrito(Dia d) => '${_dois(d.dia)}/${_dois(d.mes)}/${d.ano}';

String periodoEscrito(Viagem v) => v.inicio == v.fim
    ? diaEscrito(v.inicio)
    : '${diaEscrito(v.inicio)} a ${diaEscrito(v.fim)}';

String quantosLugares(int n) => switch (n) {
  0 => 'nenhum lugar guardado',
  1 => '1 lugar guardado',
  _ => '$n lugares guardados',
};

String _dois(int n) => '$n'.padLeft(2, '0');
