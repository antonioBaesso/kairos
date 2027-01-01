import 'package:postgres/postgres.dart' hide Result;
import 'package:postgres/postgres.dart' as pg show Result;

import '../core/result.dart';
import '../domain/armazem_comentarios.dart';
import '../domain/comentario.dart';
import 'banco_postgres.dart';
import 'identidade_de_aparelho.dart';

final class ComentariosPostgres
    implements ArmazemDeComentarios, HashesDeAparelhos {
  const ComentariosPostgres(this._banco);

  final BancoPostgres _banco;

  @override
  Future<Result<T>> transacao<T>(
    Future<Result<T>> Function(ComentariosGuardados guardados) fazer,
  ) => _banco.transacao((s) => fazer(_Guardados(s)));

  @override
  Future<Result<void>> guardar(String id, String hash, DateTime agora) =>
      _banco.transacao((s) async {
        await s.execute(
          Sql.named(
            'INSERT INTO aparelhos (id, hash, criado_em) '
            'VALUES (@id, @hash, @agora)',
          ),
          parameters: {'id': id, 'hash': hash, 'agora': agora},
        );
        return const Ok(null);
      });

  @override
  Future<Result<String?>> ler(String id) => _banco.transacao((s) async {
    final linhas = await s.execute(
      Sql.named('SELECT hash FROM aparelhos WHERE id = @id'),
      parameters: {'id': id},
    );
    return Ok(linhas.firstOrNull?[0] as String?);
  });
}

final class _Guardados implements ComentariosGuardados {
  const _Guardados(this._s);

  final TxSession _s;

  Future<pg.Result> _sql(String texto, Map<String, Object?> valores) =>
      _s.execute(Sql.named(texto), parameters: valores);

  Future<Comentario?> _um(String onde, Map<String, Object?> valores) async {
    final linhas = await _sql('SELECT * FROM comentarios WHERE $onde', valores);
    return linhas.isEmpty ? null : _ler(linhas.first.toColumnMap());
  }

  @override
  Future<List<Comentario>> listar(
    LugarComentado lugar, {
    required int limite,
    String? depoisDe,
  }) async {
    if (depoisDe != null && _temNulo(depoisDe)) return [];
    final linhas = await _sql(
      '''
SELECT * FROM comentarios
WHERE fonte = @fonte AND lugar = @lugar AND estado = 'visivel'
  ${depoisDe == null ? '' : '''
  AND (criado_em, id) < (SELECT criado_em, id FROM comentarios
    WHERE id = @depois AND fonte = @fonte AND lugar = @lugar)'''}
ORDER BY criado_em DESC, id DESC LIMIT @limite''',
      {
        'fonte': lugar.fonte,
        'lugar': lugar.id,
        'limite': limite,
        'depois': ?depoisDe,
      },
    );
    return [for (final l in linhas) _ler(l.toColumnMap())];
  }

  @override
  Future<int> contarVisiveis(LugarComentado lugar) async =>
      (await _sql(
            "SELECT count(*) FROM comentarios "
            "WHERE fonte = @fonte AND lugar = @lugar AND estado = 'visivel'",
            {'fonte': lugar.fonte, 'lugar': lugar.id},
          )).first[0]!
          as int;

  @override
  Future<Comentario?> buscar(String id) async =>
      _temNulo(id) ? null : _um('id = @id FOR UPDATE', {'id': id});

  /// O Postgres recusa esse caractere, e a falha pareceria do banco.
  static bool _temNulo(String id) => id.contains('\u0000');

  @override
  Future<Comentario?> doAutor(LugarComentado lugar, String autor) => _um(
    "fonte = @fonte AND lugar = @lugar AND autor = @autor "
    "AND estado <> 'apagado'",
    {'fonte': lugar.fonte, 'lugar': lugar.id, 'autor': autor},
  );

  @override
  Future<Comentario?> daChave(String autor, String chave) => _um(
    'autor = @autor AND chave = @chave',
    {'autor': autor, 'chave': chave},
  );

  @override
  Future<bool> inserir(Comentario c) async {
    final r = await _sql(
      '''
INSERT INTO comentarios
  (id, fonte, lugar, autor, apelido, texto, chave, estado, criado_em, editado_em)
VALUES (@id, @fonte, @lugar, @autor, @apelido, @texto, @chave, @estado,
  @criadoEm, @editadoEm)
ON CONFLICT DO NOTHING''',
      {
        'id': c.id,
        'fonte': c.lugar.fonte,
        'lugar': c.lugar.id,
        'autor': c.autor,
        'apelido': c.apelido,
        'texto': c.texto,
        'chave': c.chave,
        'estado': c.estado.name,
        'criadoEm': c.criadoEm,
        'editadoEm': TypedValue(Type.timestampTz, c.editadoEm),
      },
    );
    return r.affectedRows == 1;
  }

  @override
  Future<void> salvar(Comentario c) => _sql(
    'UPDATE comentarios SET apelido = @apelido, texto = @texto, '
    'estado = @estado, editado_em = @editadoEm WHERE id = @id',
    {
      'id': c.id,
      'apelido': c.apelido,
      'texto': c.texto,
      'estado': c.estado.name,
      'editadoEm': TypedValue(Type.timestampTz, c.editadoEm),
    },
  );

  @override
  Future<void> denunciar(
    String id,
    String autor,
    MotivoDaDenuncia motivo,
    DateTime agora,
  ) => _sql(
    'INSERT INTO denuncias (comentario, autor, motivo, criada_em) '
    'VALUES (@id, @autor, @motivo, @agora) ON CONFLICT DO NOTHING',
    {'id': id, 'autor': autor, 'motivo': motivo.name, 'agora': agora},
  );

  @override
  Future<int> contarDenuncias(String id) async =>
      (await _sql(
            'SELECT count(*) FROM denuncias '
            'WHERE comentario = @id AND NOT encerrada',
            {'id': id},
          )).first[0]!
          as int;

  @override
  Future<void> encerrarDenuncias(String id) => _sql(
    'UPDATE denuncias SET encerrada = true WHERE comentario = @id',
    {'id': id},
  );

  @override
  Future<void> esquecerEncerradas(String id) => _sql(
    'DELETE FROM denuncias WHERE comentario = @id AND encerrada',
    {'id': id},
  );

  @override
  Future<List<ComentarioDenunciado>> ocultos({required int limite}) async {
    final linhas = await _sql(
      '''
SELECT c.*, (SELECT string_agg(motivo, ',') FROM denuncias
  WHERE comentario = c.id AND NOT encerrada) AS motivos
FROM comentarios c WHERE estado = 'oculto'
ORDER BY criado_em DESC, id DESC LIMIT @limite''',
      {'limite': limite},
    );
    return [
      for (final l in linhas.map((l) => l.toColumnMap()))
        ComentarioDenunciado(
          _ler(l),
          _contar((l['motivos'] as String? ?? '').split(',')),
        ),
    ];
  }

  static Map<MotivoDaDenuncia, int> _contar(List<String> nomes) => {
    for (final m in MotivoDaDenuncia.values)
      if (nomes.contains(m.name)) m: nomes.where((n) => n == m.name).length,
  };

  static Comentario _ler(Map<String, dynamic> l) => Comentario(
    id: l['id'] as String,
    lugar: switch (LugarComentado.ler(
      l['fonte'] as String,
      l['lugar'] as String,
    )) {
      Ok(:final valor) => valor,
      Erro() => throw StateError('lugar inválido no banco'),
    },
    autor: l['autor'] as String,
    apelido: l['apelido'] as String,
    texto: l['texto'] as String,
    chave: l['chave'] as String,
    criadoEm: l['criado_em'] as DateTime,
    editadoEm: l['editado_em'] as DateTime?,
    estado: EstadoDoComentario.values.byName(l['estado'] as String),
  );
}
