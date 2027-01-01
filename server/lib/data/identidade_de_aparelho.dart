import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/result.dart';
import '../core/segredo.dart';
import '../domain/autor.dart';

/// Guarda só o hash do segredo de cada aparelho.
abstract interface class HashesDeAparelhos {
  Future<Result<void>> guardar(String id, String hash, DateTime agora);

  /// Com a conta que levou o aparelho, se alguma levou.
  Future<Result<({String hash, String? conta})?>> ler(String id);
}

/// Identidade sem login: `id.segredo`, sorteados aqui.
final class IdentidadeDeAparelho implements Autores, RegistroDeAparelhos {
  const IdentidadeDeAparelho({
    required this._hashes,
    required this._sortear,
    required this._agora,
  });

  final HashesDeAparelhos _hashes;

  /// 32 bytes sorteados, em hexadecimal.
  final String Function() _sortear;
  final DateTime Function() _agora;

  static final _formato = RegExp(r'^([0-9a-f]{64})\.([0-9a-f]{64})$');

  @override
  Future<Result<String>> registrar() async {
    final id = _sortear();
    final segredo = _sortear();
    return switch (await _hashes.guardar(id, _hash(segredo), _agora())) {
      Ok() => Ok('$id.$segredo'),
      Erro(:final falha) => Erro(falha),
    };
  }

  /// Depois de levado para uma conta, o aparelho sozinho não é mais ninguém.
  @override
  Future<Result<Autor?>> reconhecer(String credencial) async =>
      switch (await conferir(credencial)) {
        Ok(valor: (:final id, conta: null)) => Ok(Autor(id)),
        Ok() => const Ok(null),
        Erro(:final falha) => Erro(falha),
      };

  @override
  Future<Result<({String id, String? conta})?>> conferir(
    String credencial,
  ) async {
    final partes = _formato.firstMatch(credencial);
    if (partes == null) return const Ok(null);
    final id = partes[1]!;
    return switch (await _hashes.ler(id)) {
      Ok(valor: (:final hash, :final conta))
          when iguaisEmTempoFixo(hash, _hash(partes[2]!)) =>
        Ok((id: id, conta: conta)),
      Ok() => const Ok(null),
      Erro(:final falha) => Erro(falha),
    };
  }

  /// O segredo já é aleatório e longo: não precisa de um hash lento.
  static String _hash(String segredo) =>
      '${sha256.convert(utf8.encode(segredo))}';
}
