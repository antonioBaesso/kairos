import '../application/acompanhar_pontos.dart';
import '../application/buscar_pontos.dart';
import '../core/idioma.dart';

Map<String, Object?> pontosParaJson(PontosEncontrados r) => {
  'atualizadoEm': r.atualizadoEm.toIso8601String(),
  'demonstracao': r.demonstracao,
  'atribuicoes': r.atribuicoes,
  'pontos': [for (final p in r.pontos) pontoParaJson(p)],
};

/// Só o que mudou desde o evento anterior.
Map<String, Object?> mudancaParaJson(PontosMudaram m) => {
  'atualizadoEm': m.atualizadoEm.toIso8601String(),
  'alterados': [for (final p in m.alterados) pontoParaJson(p)],
  'removidos': m.removidos,
};

Map<String, Object?> pontoParaJson(PontoAgora atual) {
  final p = atual.ponto;
  return {
    'id': p.id,
    'nome': p.nome,
    'categoria': p.categoria.name,
    'lat': p.local.lat,
    'lng': p.local.lng,
    'endereco': p.endereco,
    'foto': p.foto,
    'site': p.site,
    'creditoFoto': switch (p.creditoFoto) {
      null => null,
      final c => {'autor': c.autor, 'licenca': c.licenca, 'pagina': c.pagina},
    },
    'adulto': p.adulto,
    'temas': p.temas,
    'fama': p.fama,
    'detalhes': {
      'telefone': p.detalhes.telefone,
      'instagram': p.detalhes.instagram,
      'comodidades': p.detalhes.comodidades,
      'resumo': switch (p.detalhes.resumos[idiomaAtual]) {
        null => null,
        final r => {'texto': r.texto, 'pagina': r.pagina},
      },
    },
    'aberto': atual.aberto,
    'fusoMinutos': p.fusoMinutos ?? p.horario?.fusoMinutos,
    'horario': switch (p.horario) {
      null => null,
      final h => {
        'fusoMinutos': h.fusoMinutos,
        'periodos': [
          for (final t in h.periodos)
            {'dia': t.dia, 'abre': _hora(t.abre), 'fecha': _hora(t.fecha)},
        ],
      },
    },
    'programacao': [
      for (final e in p.programacao)
        {
          'titulo': e.titulo,
          'descricao': e.descricao,
          'inicio': e.inicio.toUtc().toIso8601String(),
          'fim': e.fim?.toUtc().toIso8601String(),
        },
    ],
  };
}

String _hora(int minutos) {
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(minutos ~/ 60)}:${dois(minutos % 60)}';
}
