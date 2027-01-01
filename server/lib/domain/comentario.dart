import '../core/result.dart';

/// Um lugar na fonte dele. Os de demonstração não têm comentários.
final class LugarComentado {
  const LugarComentado._(this.fonte, this.id);

  final String fonte;
  final String id;

  static final _ids = {
    'osm': RegExp(r'^[nwr][1-9]\d{0,18}$'),
    'tm': RegExp(r'^[A-Za-z0-9_-]{1,40}$'),
  };

  static Result<LugarComentado> ler(String fonte, String id) =>
      _ids[fonte]?.hasMatch(id) ?? false
      ? Ok(LugarComentado._(fonte, id))
      : const Erro(PedidoInvalido('lugar desconhecido'));

  @override
  bool operator ==(Object other) =>
      other is LugarComentado && other.fonte == fonte && other.id == id;

  @override
  int get hashCode => Object.hash(fonte, id);
}

enum EstadoDoComentario { visivel, oculto, apagado }

final class Comentario {
  const Comentario({
    required this.id,
    required this.lugar,
    required this.autor,
    required this.apelido,
    required this.texto,
    required this.chave,
    required this.criadoEm,
    this.editadoEm,
    this.estado = EstadoDoComentario.visivel,
  });

  final String id;
  final LugarComentado lugar;

  /// Id de um `Autor`. Nunca sai do servidor.
  final String autor;
  final String apelido;
  final String texto;

  /// A mesma nas repetições de um envio.
  final String chave;
  final DateTime criadoEm;
  final DateTime? editadoEm;
  final EstadoDoComentario estado;

  Comentario editado(String apelido, String texto, DateTime agora) =>
      _com(apelido: apelido, texto: texto, editadoEm: agora);

  Comentario noEstado(EstadoDoComentario estado) => _com(estado: estado);

  /// O texto e o apelido somem de vez; a linha fica, para um envio repetido não
  /// trazer o comentário de volta.
  Comentario apagado() =>
      _com(apelido: '', texto: '', estado: EstadoDoComentario.apagado);

  Comentario _com({
    String? apelido,
    String? texto,
    DateTime? editadoEm,
    EstadoDoComentario? estado,
  }) => Comentario(
    id: id,
    lugar: lugar,
    autor: autor,
    apelido: apelido ?? this.apelido,
    texto: texto ?? this.texto,
    chave: chave,
    criadoEm: criadoEm,
    editadoEm: editadoEm ?? this.editadoEm,
    estado: estado ?? this.estado,
  );
}

enum MotivoDaDenuncia { ofensivo, spam, falso, privacidade, outro }

enum Moderacao { ocultar, restaurar, apagar }

final class ComentarioDenunciado {
  const ComentarioDenunciado(this.comentario, this.motivos);

  final Comentario comentario;
  final Map<MotivoDaDenuncia, int> motivos;
}
