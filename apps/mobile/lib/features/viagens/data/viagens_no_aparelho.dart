import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/cidade.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/viagem.dart';

/// Guarda as viagens nas preferências do app, em JSON.
final class ViagensNoAparelho implements RepositorioViagens {
  const ViagensNoAparelho(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  static const _chave = 'viagens';

  @override
  Future<Result<List<Viagem>>> ler() async {
    try {
      final texto = await _preferencias.getString(_chave);
      if (texto == null) return const Ok([]);
      if (jsonDecode(texto) case final List<Object?> viagens) {
        return Ok(viagens.map(_lerViagem).toList());
      }
      return Erro(_naoLeu);
    } on PlatformException {
      return Erro(_naoLeu);
    } on FormatException {
      return Erro(_naoLeu);
    }
  }

  @override
  Future<Result<void>> gravar(List<Viagem> viagens) async {
    try {
      await _preferencias.setString(
        _chave,
        jsonEncode([for (final v in viagens) _escreverViagem(v)]),
      );
      return const Ok(null);
    } on PlatformException {
      return Erro(
        FalhaViagem(
          tr(
            "Couldn't save on this device. Try again.",
            'Não foi possível guardar no aparelho. Tente de novo.',
          ),
        ),
      );
    }
  }

  static FalhaViagem get _naoLeu => FalhaViagem(
    tr(
      "Couldn't open the trips saved on this device.",
      'Não foi possível abrir as viagens guardadas no aparelho.',
    ),
  );
}

Map<String, Object?> _escreverViagem(Viagem v) => {
  'id': v.id,
  'nome': v.nome,
  'destino': {
    'nome': v.destino.nome,
    'regiao': v.destino.regiao,
    ..._escreverLocal(v.destino.centro),
  },
  'inicio': _escreverDia(v.inicio),
  'fim': _escreverDia(v.fim),
  'lugares': [
    for (final (ponto: l, :ficticio) in v.lugares)
      {
        'id': l.id,
        'nome': l.nome,
        'categoria': l.categoria.name,
        ..._escreverLocal(l.local),
        'endereco': l.endereco,
        'foto': l.foto?.toString(),
        if (l.site case final site?) 'site': '$site',
        if (l.adulto) 'adulto': true,
        if (l.creditoFoto case final c?)
          'creditoFoto': {
            'autor': c.autor,
            'licenca': c.licenca,
            'pagina': '${c.pagina}',
          },
        'ficticio': ficticio,
      },
  ],
};

Map<String, Object?> _escreverLocal(Coordenada c) => {
  'lat': c.lat,
  'lng': c.lng,
};

List<int> _escreverDia(Dia d) => [d.ano, d.mes, d.dia];

Viagem _lerViagem(Object? json) {
  if (json case {
    'id': final String id,
    'nome': final String nome,
    'destino': {
      'nome': final String cidade,
      'regiao': final String regiao,
      'lat': final num lat,
      'lng': final num lng,
    },
    'inicio': final List<Object?> inicio,
    'fim': final List<Object?> fim,
    'lugares': final List<Object?> lugares,
  }) {
    final viagem = Viagem.criar(
      id: id,
      nome: nome,
      destino: Cidade(
        cidade,
        regiao,
        Coordenada(lat.toDouble(), lng.toDouble()),
      ),
      inicio: _lerDia(inicio),
      fim: _lerDia(fim),
      lugares: lugares.map(_lerLugar).toList(),
    );
    if (viagem case Ok(:final valor)) return valor;
  }
  throw const FormatException('viagem');
}

LugarGuardado _lerLugar(Object? json) {
  if (json case {
    'id': final String id,
    'nome': final String nome,
    'categoria': final String categoria,
    'lat': final num lat,
    'lng': final num lng,
    'endereco': final String? endereco,
    'foto': final String? foto,
    'ficticio': final bool ficticio,
  }) {
    final ponto = PontoInteresse(
      id: id,
      nome: nome,
      categoria:
          Categoria.values.asNameMap()[categoria] ??
          (throw FormatException('categoria', categoria)),
      local: Coordenada(lat.toDouble(), lng.toDouble()),
      endereco: endereco,
      foto: foto == null ? null : Uri.parse(foto),
      creditoFoto: _credito(json['creditoFoto']),
      site: _site(json['site']),
      adulto: json['adulto'] == true,
    );
    return (ponto: ponto, ficticio: ficticio);
  }
  throw const FormatException('lugar');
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

Dia _lerDia(List<Object?> json) {
  if (json case [final int ano, final int mes, final int dia]) {
    return (ano: ano, mes: mes, dia: dia);
  }
  throw const FormatException('dia');
}
