import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/asymmetric/api.dart';
import 'package:pointycastle/digests/sha256.dart';
import 'package:pointycastle/pointycastle.dart' show PublicKeyParameter;
import 'package:pointycastle/signers/rsa_signer.dart';

import '../core/relogio.dart';
import '../core/result.dart';
import '../domain/autor.dart';
import 'base64_url.dart';
import 'chaves_do_google.dart';

/// Reconhece quem entrou numa conta pelo token do Firebase, conferido aqui
/// mesmo. Segue https://firebase.google.com/docs/auth/admin/verify-id-tokens
///
/// Do token só sai um pseudônimo: nem o e-mail nem o id do Firebase vão para o
/// banco ou para o log.
final class ContasDoFirebase implements Autores {
  ContasDoFirebase({
    required this._projeto,
    required String segredo,
    required this._chaves,
    required this._relogio,
  }) : _pseudonimo = Hmac(sha256, utf8.encode(segredo));

  final String _projeto;
  final ChavesDoGoogle _chaves;
  final Relogio _relogio;
  final Hmac _pseudonimo;

  /// Um token do Firebase com e-mail tem cerca de 1.000 caracteres.
  static const _maximo = 4096;

  /// Os relógios do Google e do servidor não andam iguais.
  static const _folga = Duration(minutes: 1);

  static const _haPouco = Duration(minutes: 5);

  static const _naoVale = Erro<Autor?>(
    NaoReconhecido('sessão não reconhecida; entre de novo'),
  );

  static const _oid = '0609608648016503040201';

  @override
  Future<Result<Autor?>> reconhecer(String credencial) async {
    final token = _ler(credencial);
    if (token == null) return _naoVale;
    switch (await _chaves.buscar(token.chave)) {
      case Erro(:final falha):
        return Erro(falha);
      case Ok(valor: final chave):
        return chave != null &&
                _assinou(chave, token.assinado, token.assinatura)
            ? Ok(
                Autor.conta(
                  'conta-${_pseudonimo.convert(utf8.encode(token.pessoa))}',
                  confirmado: token.confirmado,
                  entrouHaPouco: token.entrouHaPouco,
                ),
              )
            : _naoVale;
    }
  }

  /// Nulo se não serve, antes mesmo de olhar a assinatura.
  ({
    String chave,
    String pessoa,
    bool confirmado,
    bool entrouHaPouco,
    Uint8List assinado,
    Uint8List assinatura,
  })?
  _ler(String texto) {
    final partes = texto.split('.');
    if (texto.length > _maximo || partes.length != 3) return null;
    try {
      final cabecalho = jsonDecode(utf8.decode(lerBase64Url(partes[0])));
      final dados = jsonDecode(utf8.decode(lerBase64Url(partes[1])));
      // O algoritmo é fixo: aceitar o que o token diz deixaria forjar um
      if (cabecalho case {'alg': 'RS256', 'kid': final String chave}) {
        if (dados
            case {
              'aud': final String projeto,
              'iss': final String emissor,
              'sub': final String pessoa,
              'exp': final int vence,
              'iat': final int emitido,
              'auth_time': final int entrou,
            }
            when projeto == _projeto &&
                emissor == 'https://securetoken.google.com/$_projeto' &&
                pessoa.isNotEmpty &&
                pessoa.length <= 128 &&
                _depois(vence) &&
                !_depois(emitido, _folga) &&
                !_depois(entrou, _folga)) {
          return (
            chave: chave,
            pessoa: pessoa,
            confirmado: dados['email_verified'] == true,
            entrouHaPouco: _depois(entrou + _haPouco.inSeconds),
            assinado: ascii.encode('${partes[0]}.${partes[1]}'),
            assinatura: lerBase64Url(partes[2]),
          );
        }
      }
    } on FormatException {
      // Como qualquer outro que não serve
    }
    return null;
  }

  bool _depois(int segundos, [Duration folga = Duration.zero]) =>
      segundos * 1000 > _relogio.agora().add(folga).millisecondsSinceEpoch;

  static bool _assinou(
    RSAPublicKey chave,
    Uint8List assinado,
    Uint8List assinatura,
  ) {
    if (assinatura.length != (chave.modulus!.bitLength + 7) ~/ 8) return false;
    final conferir = RSASigner(SHA256Digest(), _oid)
      ..init(false, PublicKeyParameter<RSAPublicKey>(chave));
    return conferir.verifySignature(assinado, RSASignature(assinatura));
  }
}
