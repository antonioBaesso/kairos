import 'dart:async';
import 'dart:io';

import 'package:postgres/postgres.dart' hide Result;

import '../core/log.dart';
import '../core/result.dart';

/// A conexão com o Postgres. Abre no primeiro uso: o servidor sobe mesmo com o
/// banco fora do ar e volta a funcionar quando ele volta.
final class BancoPostgres {
  BancoPostgres._(this._conexoes, this._registrar);

  /// Nulo se o endereço não serve.
  static BancoPostgres? abrir(String url, Registrar registrar) {
    try {
      final endereco = Uri.parse(url);
      final parametros = {
        'connect_timeout': '5',
        'query_timeout': '5',
        'max_connection_count': '5',
        ...endereco.queryParameters,
        // O Neon o manda, e o pacote recusa o que não conhece
      }..remove('channel_binding');
      return BancoPostgres._(
        Pool<void>.withUrl('${endereco.replace(queryParameters: parametros)}'),
        registrar,
      );
    } on FormatException {
      return null;
    } catch (e) {
      // O pacote lança ArgumentError, e a mensagem dele repete o endereço
      if (e is ArgumentError) return null;
      rethrow;
    }
  }

  final Pool<void> _conexoes;
  final Registrar _registrar;
  Future<void>? _tabelas;

  static const _maximo = Duration(seconds: 12);

  Future<Result<T>> transacao<T>(
    Future<Result<T>> Function(TxSession sessao) fazer,
  ) async {
    try {
      return await () async {
        await (_tabelas ??= _criarTabelas());
        return _conexoes.runTx(fazer);
      }().timeout(_maximo);
    } on PgException catch (e) {
      // A mensagem do banco pode repetir o comentário: só vai o código
      _falhou(e is ServerException ? 'código ${e.code}' : '${e.runtimeType}');
    } on IOException catch (e) {
      _falhou('${e.runtimeType}');
    } on TimeoutException {
      _falhou('demorou demais');
    }
    return const Erro(
      ComentariosIndisponiveis('os comentários estão fora do ar'),
    );
  }

  void _falhou(String causa) => _registrar('Banco: $causa');

  Future<void> _criarTabelas() async {
    try {
      await _conexoes.runTx((s) async {
        // Duas cópias do servidor subindo juntas brigariam pelas tabelas
        await s.execute('SELECT pg_advisory_xact_lock(20270101)');
        for (final comando in _esquema) {
          await s.execute(comando);
        }
      });
    } catch (_) {
      _tabelas = null;
      rethrow;
    }
  }

  Future<void> fechar() => _conexoes.close();
}

const _esquema = [
  '''
CREATE TABLE IF NOT EXISTS aparelhos (
  id text PRIMARY KEY,
  hash text NOT NULL,
  criado_em timestamptz NOT NULL
)''',
  '''
CREATE TABLE IF NOT EXISTS vinculos (
  aparelho text PRIMARY KEY REFERENCES aparelhos (id),
  conta text NOT NULL,
  criado_em timestamptz NOT NULL
)''',
  'CREATE INDEX IF NOT EXISTS vinculos_da_conta ON vinculos (conta)',
  '''
CREATE TABLE IF NOT EXISTS contas_excluidas (
  conta text PRIMARY KEY,
  excluida_em timestamptz NOT NULL
)''',
  '''
CREATE TABLE IF NOT EXISTS comentarios (
  id text PRIMARY KEY,
  fonte text NOT NULL,
  lugar text NOT NULL,
  autor text NOT NULL,
  apelido text NOT NULL,
  texto text NOT NULL,
  chave text NOT NULL,
  estado text NOT NULL CHECK (estado IN ('visivel', 'oculto', 'apagado')),
  criado_em timestamptz NOT NULL,
  editado_em timestamptz,
  UNIQUE (autor, chave)
)''',
  '''
CREATE UNIQUE INDEX IF NOT EXISTS um_por_autor_e_lugar
  ON comentarios (fonte, lugar, autor) WHERE estado <> 'apagado\'''',
  '''
CREATE INDEX IF NOT EXISTS comentarios_do_lugar
  ON comentarios (fonte, lugar, criado_em DESC, id DESC)
  WHERE estado = 'visivel\'''',
  '''
CREATE TABLE IF NOT EXISTS denuncias (
  comentario text NOT NULL REFERENCES comentarios (id),
  autor text NOT NULL,
  motivo text NOT NULL,
  criada_em timestamptz NOT NULL,
  encerrada boolean NOT NULL DEFAULT false,
  PRIMARY KEY (comentario, autor)
)''',
];
