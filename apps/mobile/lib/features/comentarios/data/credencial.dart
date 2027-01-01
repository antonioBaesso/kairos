import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kairos/core/result.dart';

import '../domain/comentario.dart';

/// Onde fica o segredo que prova de quem são os comentários. Não vai para cópia
/// de segurança nem para outro aparelho.
abstract interface class CofreDaCredencial {
  /// Nula se ainda não há. Falha se o cofre não abrir: trocar a credencial aí
  /// tiraria da pessoa os comentários dela.
  Future<Result<String?>> ler();

  /// Falso se não guardou.
  Future<bool> guardar(String credencial);
  Future<void> apagar();
}

final class CofreDoAparelho implements CofreDaCredencial {
  const CofreDoAparelho([
    this._cofre = const FlutterSecureStorage(
      // O padrão apaga tudo quando não consegue ler, e a pessoa perderia os
      // comentários dela
      aOptions: AndroidOptions(resetOnError: false),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  ]);

  final FlutterSecureStorage _cofre;

  static const _nome = 'comentarios_credencial';

  @override
  Future<Result<String?>> ler() async {
    try {
      return Ok(await _cofre.read(key: _nome));
    } on PlatformException {
      return const Erro(FalhaComentarios(MotivoSemComentario.foraDoAr));
    }
  }

  @override
  Future<bool> guardar(String credencial) async {
    try {
      await _cofre.write(key: _nome, value: credencial);
      return true;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> apagar() async {
    try {
      await _cofre.delete(key: _nome);
    } on PlatformException {
      // A próxima gravação a substitui
    }
  }
}
