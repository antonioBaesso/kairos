import '../domain/ponto.dart';

/// Lê o `opening_hours` do OpenStreetMap. Entende dias da semana e horas, que
/// são a maioria; com qualquer outra coisa (feriados, meses, "até o último
/// cliente") devolve nulo, para a tela dizer "horário não informado".
///
/// Regras separadas por `;` substituem as anteriores nos mesmos dias. As
/// separadas por `,` somam.
Horario? lerHorarioOsm(String? texto, int? fusoMinutos) {
  if (texto == null || fusoMinutos == null) return null;
  final limpo = texto.trim().replaceAll(RegExp('[–—]'), '-');
  if (limpo == '24/7') {
    return Horario(
      fusoMinutos: fusoMinutos,
      periodos: [
        for (var dia = 1; dia <= 7; dia++) Periodo(dia: dia, abre: 0, fecha: 0),
      ],
    );
  }
  final porDia = <int, List<Periodo>>{};
  for (final regra in limpo.split(';')) {
    // Um `;` no fim é comum e não diz nada
    if (regra.trim().isEmpty) continue;
    final lida = _regra(regra.trim());
    if (lida == null) return null;
    porDia.addAll(lida);
  }
  if (porDia.isEmpty) return null;
  return Horario(
    fusoMinutos: fusoMinutos,
    periodos: [for (var dia = 1; dia <= 7; dia++) ...?porDia[dia]],
  );
}

const _nomes = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
final _dias = RegExp(r'^([A-Z][a-z])(?:\s*-\s*([A-Z][a-z]))?(?:\s+(.+))?$');
final _horas = RegExp(r'^(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})$');

/// Os períodos de cada dia que a regra cita. Vazio num dia quer dizer fechado.
Map<int, List<Periodo>>? _regra(String regra) {
  final porDia = <int, List<Periodo>>{};
  var dias = <int>{};
  // Dias seguidos sem hora entre eles, como em "Mo,We 10:00-12:00"
  var juntando = false;
  for (final parte in regra.split(',')) {
    var resto = parte.trim();
    if (_dias.firstMatch(resto) case final m?) {
      final intervalo = _intervalo(m[1]!, m[2]);
      if (intervalo == null) return null;
      dias = juntando ? {...dias, ...intervalo} : intervalo;
      juntando = m[3] == null;
      if (juntando) continue;
      resto = m[3]!;
    } else if (juntando) {
      return null;
    } else if (dias.isEmpty) {
      dias = {1, 2, 3, 4, 5, 6, 7};
    }
    if (resto == 'off' || resto == 'closed') {
      for (final d in dias) {
        porDia[d] = [];
      }
      continue;
    }
    final horas = _periodo(resto);
    if (horas == null) return null;
    for (final d in dias) {
      (porDia[d] ??= []).add(
        Periodo(dia: d, abre: horas.abre, fecha: horas.fecha),
      );
    }
  }
  return juntando ? null : porDia;
}

/// De "Mo" ou "Sa-Tu", que passa pelo domingo.
Set<int>? _intervalo(String de, String? ate) {
  final inicio = _nomes.indexOf(de);
  final fim = ate == null ? inicio : _nomes.indexOf(ate);
  if (inicio < 0 || fim < 0) return null;
  return {for (var i = 0; i <= (fim - inicio) % 7; i++) (inicio + i) % 7 + 1};
}

({int abre, int fecha})? _periodo(String texto) {
  final m = _horas.firstMatch(texto);
  if (m == null) return null;
  final [h1, m1, h2, m2] = [for (var i = 1; i <= 4; i++) int.parse(m[i]!)];
  final (abre, fecha) = (h1 * 60 + m1, h2 * 60 + m2);
  const dia = 24 * 60;
  // "20:00-26:00" termina às 2:00 do dia seguinte
  final duracao = fecha > abre ? fecha - abre : fecha + dia - abre;
  if (m1 > 59 || m2 > 59 || abre >= dia || fecha == abre || duracao > dia) {
    return null;
  }
  return (abre: abre, fecha: fecha % dia);
}
