import '../domain/comentario.dart';

/// Lança [FormatException] se faltar algo.
Comentario lerComentario(Object? json) {
  if (json case {
    'id': final String id,
    'apelido': final String apelido,
    'texto': final String texto,
    'criadoEm': final String criadoEm,
    'editadoEm': final String? editadoEm,
    'meu': final bool meu,
    'oculto': final bool oculto,
  }) {
    return Comentario(
      id: id,
      apelido: apelido,
      texto: texto,
      criadoEm: DateTime.parse(criadoEm),
      editadoEm: editadoEm == null ? null : DateTime.parse(editadoEm),
      meu: meu,
      oculto: oculto,
    );
  }
  throw const FormatException('comentário');
}

Map<String, Object?> escreverComentario(Comentario c) => {
  'id': c.id,
  'apelido': c.apelido,
  'texto': c.texto,
  'criadoEm': c.criadoEm.toUtc().toIso8601String(),
  'editadoEm': c.editadoEm?.toUtc().toIso8601String(),
  'meu': c.meu,
  'oculto': c.oculto,
};

PaginaDeComentarios lerPagina(Object? json, DateTime lidaEm) {
  if (json case {
    'total': final int total,
    'comentarios': final List<Object?> comentarios,
    'proximo': final String? proximo,
    'meu': final Object? meu,
  }) {
    // Um servidor ou uma leitura de antes das contas só traz `meu`
    final meus = json['meus'];
    return PaginaDeComentarios(
      total: total,
      comentarios: comentarios.map(lerComentario).toList(),
      lidaEm: lidaEm,
      proximo: proximo,
      meus: meus is List<Object?>
          ? meus.map(lerComentario).toList()
          : [if (meu != null) lerComentario(meu)],
    );
  }
  throw const FormatException('comentários');
}
