import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pointycastle/export.dart';

const projeto = 'kairos-teste';
const segredoDeConta = 'segredo-de-conta-com-32-caracteres';

/// Assina tokens como o Firebase e publica as chaves como o Google, sem rede.
/// As chaves são curtas só para o teste ser rápido.
final class GoogleFalso {
  GoogleFalso(this.agora) {
    trocarChave('chave-1');
  }

  final DateTime Function() agora;
  final _chaves = <String, AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey>>{};
  late String atual;
  int buscas = 0;
  bool foraDoAr = false;
  String? resposta;

  static final _geradas = <String, AsymmetricKeyPair<PublicKey, PrivateKey>>{};

  /// As anteriores deixam de ser publicadas, mas ainda assinam.
  final _publicadas = <String>{};

  void trocarChave(String id) {
    atual = id;
    _publicadas
      ..clear()
      ..add(id);
    final par = _geradas.putIfAbsent(id, () {
      final acaso = FortunaRandom()
        ..seed(
          KeyParameter(
            Uint8List.fromList([
              for (var i = 0; i < 32; i++) Random(id.hashCode + i).nextInt(256),
            ]),
          ),
        );
      return (RSAKeyGenerator()..init(
            ParametersWithRandom(
              RSAKeyGeneratorParameters(BigInt.from(65537), 1024, 32),
              acaso,
            ),
          ))
          .generateKeyPair();
    });
    _chaves[id] = AsymmetricKeyPair(
      par.publicKey as RSAPublicKey,
      par.privateKey as RSAPrivateKey,
    );
  }

  late final http.Client cliente = MockClient((pedido) async {
    buscas++;
    if (foraDoAr) throw http.ClientException('sem rede', pedido.url);
    return http.Response(
      resposta ??
          jsonEncode({
            'keys': [
              for (final id in _publicadas)
                {
                  'kid': id,
                  'kty': 'RSA',
                  'alg': 'RS256',
                  'use': 'sig',
                  'n': _numero(_chaves[id]!.publicKey.modulus!),
                  'e': _numero(_chaves[id]!.publicKey.publicExponent!),
                },
            ],
          }),
      200,
      headers: {'cache-control': 'public, max-age=3600, must-revalidate'},
    );
  });

  /// [cabecalho] e [dados] trocam ou, com nulo, tiram campos.
  String token(
    String pessoa, {
    bool confirmado = true,
    String? chave,
    Map<String, Object?> cabecalho = const {},
    Map<String, Object?> dados = const {},
  }) {
    final segundos = agora().millisecondsSinceEpoch ~/ 1000;
    final topo = {'alg': 'RS256', 'kid': atual, 'typ': 'JWT', ...cabecalho};
    final corpo = {
      'iss': 'https://securetoken.google.com/$projeto',
      'aud': projeto,
      'auth_time': segundos,
      'iat': segundos,
      'exp': segundos + 3600,
      'sub': pessoa,
      'user_id': pessoa,
      'email': '$pessoa@exemplo.com',
      'email_verified': confirmado,
      ...dados,
    };
    String escrever(Map<String, Object?> m) => _base64(
      utf8.encode(jsonEncode({...m}..removeWhere((_, v) => v == null))),
    );
    final assinado = '${escrever(topo)}.${escrever(corpo)}';
    final assinar = RSASigner(SHA256Digest(), '0609608648016503040201')
      ..init(
        true,
        PrivateKeyParameter<RSAPrivateKey>(_chaves[chave ?? atual]!.privateKey),
      );
    final assinatura = assinar.generateSignature(ascii.encode(assinado));
    return '$assinado.${_base64(assinatura.bytes)}';
  }

  static String _base64(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static String _numero(BigInt n) {
    final hexa = n.toRadixString(16);
    final par = hexa.length.isOdd ? '0$hexa' : hexa;
    return _base64([
      for (var i = 0; i < par.length; i += 2)
        int.parse(par.substring(i, i + 2), radix: 16),
    ]);
  }
}
