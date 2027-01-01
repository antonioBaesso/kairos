import 'package:postgres/postgres.dart' hide Result;
import 'package:postgres/postgres.dart' as pg show Result;

import '../core/result.dart';
import '../domain/armazem_comentarios.dart';
import '../domain/comentario.dart';
import '../domain/vinculos.dart';
import 'banco_postgres.dart';
import 'identidade_de_aparelho.dart';

final class ComentariosPostgres
    implements ArmazemDeComentarios, HashesDeAparelhos, Vinculos {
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
  Future<Result<({String hash, String? conta})?>> ler(String id) =>
      _banco.transacao((s) async {
        final linhas = await s.execute(
          Sql.named(
            'SELECT a.hash, v.conta FROM aparelhos a '
            'LEFT JOIN vinculos v ON v.aparelho = a.id WHERE a.id = @id',
          ),
          parameters: {'id': id},
        );
        return Ok(switch (linhas.firstOrNull) {
          final l? => (hash: l[0]! as String, conta: l[1] as String?),
          null => null,
        });
      });

  @override
  Future<Result<Set<String>?>> aparelhosDa(String conta) =>
      _banco.transacao((s) async {
        final linhas = await s.execute(
          Sql.named(
            'SELECT aparelho, false FROM vinculos WHERE conta = @conta '
            'UNION ALL SELECT conta, true FROM contas_excluidas '
            'WHERE conta = @conta',
          ),
          parameters: {'conta': conta},
        );
        return Ok(
          linhas.any((l) => l[1]! as bool)
              ? null
              : {for (final l in linhas) l[0]! as String},
        );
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
  Future<List<Comentario>> dosAutores(
    LugarComentado lugar,
    Set<String> autores,
  ) async {
    final linhas = await _sql(
      'SELECT * FROM comentarios '
      'WHERE fonte = @fonte AND lugar = @lugar AND autor = ANY(@autores) '
      "AND estado <> 'apagado' ORDER BY criado_em DESC, id DESC",
      {'fonte': lugar.fonte, 'lugar': lugar.id, 'autores': _lista(autores)},
    );
    return [for (final l in linhas) _ler(l.toColumnMap())];
  }

  static TypedValue _lista(Set<String> textos) =>
      TypedValue(Type.textArray, textos.toList());

  @override
  Future<Comentario?> daChave(Set<String> autores, String chave) => _um(
    'autor = ANY(@autores) AND chave = @chave',
    {'autores': _lista(autores), 'chave': chave},
  );

  @override
  Future<int> contarDoAutor(String autor) async =>
      (await _sql(
            'SELECT count(*) FROM comentarios '
            "WHERE autor = @autor AND estado <> 'apagado'",
            {'autor': autor},
          )).first[0]!
          as int;

  @override
  Future<String> vincular(String aparelho, String conta, DateTime agora) async {
    await _sql(
      'INSERT INTO vinculos (aparelho, conta, criado_em) '
      'VALUES (@aparelho, @conta, @agora) ON CONFLICT DO NOTHING',
      {'aparelho': aparelho, 'conta': conta, 'agora': agora},
    );
    return (await _sql(
          'SELECT conta FROM vinculos WHERE aparelho = @aparelho',
          {'aparelho': aparelho},
        )).single[0]!
        as String;
  }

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
  Future<bool> contaAberta(String conta) async {
    await _sql('SELECT pg_advisory_xact_lock(hashtextextended(@conta, 0))', {
      'conta': conta,
    });
    return (await _sql('SELECT 1 FROM contas_excluidas WHERE conta = @conta', {
      'conta': conta,
    })).isEmpty;
  }

  /// A conta e os aparelhos dela.
  static const _ids =
      '(SELECT @conta UNION SELECT aparelho FROM vinculos WHERE conta = @conta)';

  @override
  Future<List<Comentario>> daConta(String conta) async {
    final linhas = await _sql(
      "SELECT * FROM comentarios WHERE autor IN $_ids "
      "AND estado <> 'apagado' FOR UPDATE",
      {'conta': conta},
    );
    return [for (final l in linhas) _ler(l.toColumnMap())];
  }

  @override
  Future<void> fecharConta(
    String conta,
    DateTime agora, {
    required DateTime esquecer,
  }) async {
    // Sem autoria, as da conta e as dos aparelhos contariam como de várias
    // pessoas: fica uma por comentário
    await _sql(
      'DELETE FROM denuncias d USING denuncias o '
      'WHERE d.comentario = o.comentario AND d.autor > o.autor '
      'AND d.autor IN $_ids AND o.autor IN $_ids',
      {'conta': conta},
    );
    await _sql(
      "UPDATE denuncias SET autor = 'excluida-' || gen_random_uuid() "
      'WHERE autor IN $_ids',
      {'conta': conta},
    );
    final saem = await _sql(
      'DELETE FROM vinculos WHERE conta = @conta RETURNING aparelho',
      {'conta': conta},
    );
    await _sql('DELETE FROM aparelhos WHERE id = ANY(@ids)', {
      'ids': _lista({for (final l in saem) l[0]! as String}),
    });
    await _sql(
      'INSERT INTO contas_excluidas (conta, excluida_em) '
      'VALUES (@conta, @agora) ON CONFLICT DO NOTHING',
      {'conta': conta, 'agora': agora},
    );
    await _sql('DELETE FROM contas_excluidas WHERE excluida_em < @esquecer', {
      'esquecer': esquecer,
    });
  }

  @override
  Future<bool> jaDenunciou(String id, Set<String> autores) async => (await _sql(
    'SELECT 1 FROM denuncias '
    'WHERE comentario = @id AND autor = ANY(@autores) LIMIT 1',
    {'id': id, 'autores': _lista(autores)},
  )).isNotEmpty;

  @override
  Future<int> contarDenuncias(String id) async =>
      (await _sql(
            'SELECT count(DISTINCT coalesce(v.conta, d.autor)) '
            'FROM denuncias d LEFT JOIN vinculos v ON v.aparelho = d.autor '
            'WHERE d.comentario = @id AND NOT d.encerrada',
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
