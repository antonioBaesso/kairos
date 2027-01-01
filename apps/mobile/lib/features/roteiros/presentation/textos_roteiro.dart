import 'package:kairos/core/dia.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/mapa/domain/quando.dart';

import '../domain/roteiro_agendado.dart';

/// "Restaurante e cinema". Com um lugar escondido, não diz nada dele.
String tituloDoRoteiro(RoteiroAgendado r, {required bool permitido}) {
  if (!permitido) {
    return tr('Unavailable itinerary', 'Roteiro indisponível');
  }
  final tipos = {for (final p in r.paradas) p.lugar.categoria.nome}.toList();
  final nomes = [tipos.first, for (final t in tipos.skip(1)) t.toLowerCase()];
  return nomes.length == 1
      ? nomes.single
      : '${nomes.take(nomes.length - 1).join(', ')} ${tr('and', 'e')} '
            '${nomes.last}';
}

/// "28/12/2026, das 19:00 às 23:00".
String quandoAcontece(RoteiroAgendado r) {
  final (de, ate) = (
    horaEscrita(r.inicio, r.fusoMinutos),
    horaEscrita(r.fim, r.fusoMinutos),
  );
  final dia = diaEscrito(r.dia);
  return tr('$dia, from $de to $ate', '$dia, das $de às $ate');
}

String quantasParadas(int n) =>
    n == 1 ? tr('1 stop', '1 parada') : tr('$n stops', '$n paradas');
