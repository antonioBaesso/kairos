import 'coordenada.dart';
import 'horario.dart';
import 'ponto_interesse.dart';

/// Como um lugar fica no aparelho, para abrir depois sem conexão. O que
/// envelhece depressa, como programação e contatos, não vai.
Map<String, Object?> escreverLugar(PontoInteresse l) => {
  'id': l.id,
  'nome': l.nome,
  'categoria': l.categoria.name,
  'lat': l.local.lat,
  'lng': l.local.lng,
  'endereco': l.endereco,
  'foto': l.foto?.toString(),
  if (l.creditoFoto case final c?)
    'creditoFoto': {
      'autor': c.autor,
      'licenca': c.licenca,
      'pagina': '${c.pagina}',
    },
  'fusoMinutos': ?l.fusoMinutos,
  if (l.horario case final h?)
    'horario': {
      'fusoMinutos': h.fusoMinutos,
      'periodos': [
        for (final p in h.periodos) [p.dia, p.abre, p.fecha],
      ],
    },
  'adulto': l.adulto,
};

/// Lança [FormatException] se não for o que [escreverLugar] escreve.
///
/// Sem a marca adulto, o lugar não é aceito: ele poderia aparecer para quem
/// escondeu os adultos.
PontoInteresse lerLugarGuardado(Object? json) {
  if (json
      case {
        'id': final String id,
        'nome': final String nome,
        'categoria': final String categoria,
        'lat': final num lat,
        'lng': final num lng,
        'endereco': final String? endereco,
        'foto': final String? foto,
        'adulto': final bool adulto,
      }
      when lat.abs() <= 90 && lng.abs() <= 180) {
    return PontoInteresse(
      id: id,
      nome: nome,
      categoria:
          Categoria.values.asNameMap()[categoria] ??
          (throw FormatException('categoria', categoria)),
      local: Coordenada(lat.toDouble(), lng.toDouble()),
      endereco: endereco,
      foto: foto == null ? null : Uri.parse(foto),
      creditoFoto: switch (json['creditoFoto']) {
        {
          'autor': final String? autor,
          'licenca': final String licenca,
          'pagina': final String pagina,
        } =>
          CreditoFoto(
            autor: autor,
            licenca: licenca,
            pagina: Uri.parse(pagina),
          ),
        _ => null,
      },
      fusoMinutos: switch (json['fusoMinutos']) {
        final int fuso => fuso,
        _ => null,
      },
      horario: switch (json['horario']) {
        null => null,
        final h => _lerHorario(h),
      },
      adulto: adulto,
    );
  }
  throw const FormatException('lugar guardado');
}

Horario _lerHorario(Object json) {
  if (json case {
    'fusoMinutos': final int fuso,
    'periodos': final List<Object?> periodos,
  }) {
    return Horario(
      fusoMinutos: fuso,
      periodos: [
        for (final p in periodos)
          if (p case [final int dia, final int abre, final int fecha])
            Periodo(dia: dia, abre: abre, fecha: fecha)
          else
            throw const FormatException('período'),
      ],
    );
  }
  throw const FormatException('horário');
}
