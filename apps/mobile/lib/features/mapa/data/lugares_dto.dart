import '../domain/coordenada.dart';
import '../domain/detalhes.dart';
import '../domain/horario.dart';
import '../domain/lugares_proximos.dart';
import '../domain/ponto_interesse.dart';

/// Lê a resposta de `/v1/pontos`, descrita em `docs/API.md`.
/// Lança [FormatException] se ela não seguir o contrato.
LugaresProximos lerLugares(Object? json) {
  if (json case {
    'atualizadoEm': final String atualizadoEm,
    'demonstracao': final bool demonstracao,
    'atribuicoes': final List<Object?> atribuicoes,
    'pontos': final List<Object?> pontos,
  }) {
    return LugaresProximos(
      lugares: _lugares(pontos),
      atualizadoEm: DateTime.parse(atualizadoEm).toUtc(),
      demonstracao: demonstracao,
      atribuicoes: atribuicoes.whereType<String>().toList(),
    );
  }
  throw const FormatException('resposta fora do contrato');
}

/// Lê o evento `mudanca` de `/v1/pontos/stream`.
LugaresMudaram lerMudanca(Object? json) {
  if (json case {
    'atualizadoEm': final String atualizadoEm,
    'alterados': final List<Object?> alterados,
    'removidos': final List<Object?> removidos,
  }) {
    return LugaresMudaram(
      alterados: _lugares(alterados),
      removidos: removidos.whereType<String>().toSet(),
      atualizadoEm: DateTime.parse(atualizadoEm).toUtc(),
    );
  }
  throw const FormatException('mudança fora do contrato');
}

/// Um lugar com defeito não derruba os outros. Se todos tiverem, o defeito é
/// da resposta.
List<PontoInteresse> _lugares(List<Object?> json) {
  final lidos = <PontoInteresse>[];
  FormatException? erro;
  for (final item in json) {
    try {
      lidos.add(lerLugar(item));
    } on FormatException catch (e) {
      erro = e;
    }
  }
  if (lidos.isEmpty && erro != null) throw erro;
  return lidos;
}

/// Lança [FormatException] se o lugar não seguir o contrato.
PontoInteresse lerLugar(Object? json) {
  if (json
      case {
        'id': final String id,
        'nome': final String nome,
        'categoria': final String categoria,
        'lat': final num lat,
        'lng': final num lng,
        'endereco': final String? endereco,
        'foto': final String? foto,
        'horario': final Object? horario,
        'programacao': final List<Object?> programacao,
      }
      when lat.abs() <= 90 && lng.abs() <= 180) {
    return PontoInteresse(
      id: id,
      nome: nome,
      categoria:
          Categoria.values.asNameMap()[categoria] ??
          (throw FormatException('categoria desconhecida', categoria)),
      local: Coordenada(lat.toDouble(), lng.toDouble()),
      endereco: endereco,
      foto: foto == null ? null : Uri.parse(foto),
      creditoFoto: _credito(json['creditoFoto']),
      site: _site(json['site']),
      horario: horario == null ? null : _horario(horario),
      fusoMinutos: switch (json) {
        {'fusoMinutos': final int fuso} => fuso,
        _ => null,
      },
      programacao: programacao.map(_programacao).toList(),
      temas: switch (json['temas']) {
        final List<Object?> temas => temas.whereType<String>().toList(),
        _ => const [],
      },
      fama: switch (json['fama']) {
        final int fama => fama.clamp(0, 5),
        _ => 0,
      },
      detalhes: _detalhes(json['detalhes']),
      adulto: json['adulto'] == true,
    );
  }
  throw const FormatException('lugar fora do contrato');
}

/// Um servidor mais antigo não os manda.
Detalhes _detalhes(Object? json) {
  if (json is! Map<String, Object?>) return const Detalhes();
  return Detalhes(
    resumo: switch (json['resumo']) {
      {'texto': final String texto, 'pagina': final String pagina} =>
        switch (_site(pagina)) {
          final pagina? => (texto: texto, pagina: pagina),
          null => null,
        },
      _ => null,
    },
    telefone: switch (json['telefone']) {
      final String telefone when telefone.contains(RegExp(r'\d')) => telefone,
      _ => null,
    },
    instagram: switch (json['instagram']) {
      final String perfil when RegExp(r'^[\w.]+$').hasMatch(perfil) => perfil,
      _ => null,
    },
    comodidades: switch (json['comodidades']) {
      final List<Object?> codigos => [
        for (final c in codigos) ?Comodidade.ler(c),
      ],
      _ => const [],
    },
  );
}

CreditoFoto? _credito(Object? json) => switch (json) {
  {
    'autor': final String? autor,
    'licenca': final String licenca,
    'pagina': final String pagina,
  } =>
    CreditoFoto(autor: autor, licenca: licenca, pagina: Uri.parse(pagina)),
  _ => null,
};

/// Só endereço web: qualquer outro abriria algo fora do navegador.
Uri? _site(Object? json) {
  final site = json is String ? Uri.tryParse(json) : null;
  return site != null &&
          (site.isScheme('https') || site.isScheme('http')) &&
          site.host.isNotEmpty
      ? site
      : null;
}

Horario _horario(Object json) {
  if (json case {
    'fusoMinutos': final int fuso,
    'periodos': final List<Object?> periodos,
  }) {
    return Horario(
      fusoMinutos: fuso,
      periodos: [
        for (final p in periodos)
          if (p case {
            'dia': final int dia,
            'abre': final String abre,
            'fecha': final String fecha,
          })
            Periodo(dia: dia, abre: _minutos(abre), fecha: _minutos(fecha))
          else
            throw const FormatException('período fora do contrato'),
      ],
    );
  }
  throw const FormatException('horário fora do contrato');
}

Programacao _programacao(Object? json) {
  if (json case {
    'titulo': final String titulo,
    'descricao': final String descricao,
    'inicio': final String inicio,
    'fim': final String? fim,
  }) {
    return Programacao(
      titulo: titulo,
      descricao: descricao,
      inicio: DateTime.parse(inicio).toUtc(),
      fim: fim == null ? null : DateTime.parse(fim).toUtc(),
    );
  }
  throw const FormatException('programação fora do contrato');
}

int _minutos(String hora) {
  final partes = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(hora);
  if (partes == null) throw FormatException('hora inválida', hora);
  return int.parse(partes[1]!) * 60 + int.parse(partes[2]!);
}
