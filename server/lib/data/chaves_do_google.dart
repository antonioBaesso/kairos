import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pointycastle/asymmetric/api.dart';

import '../core/log.dart';
import '../core/relogio.dart';
import '../core/result.dart';
import 'base64_url.dart';
import 'pedido_externo.dart';

/// As chaves públicas com que se confere quem assinou um token do Firebase.
/// Ficam na memória pelo tempo que o Google diz, e não se busca a cada pedido.
final class ChavesDoGoogle {
  ChavesDoGoogle(this._cliente, this._relogio, this._registrar);

  final http.Client _cliente;
  final Relogio _relogio;
  final Registrar _registrar;

  var _chaves = const <String, RSAPublicKey>{};
  DateTime? _valemAte;
  DateTime? _ultimaBusca;
  bool _buscou = false;
  Future<void>? _buscando;

  static final _endereco = Uri.parse(
    'https://www.googleapis.com/service_accounts/v1/jwk/'
    'securetoken@system.gserviceaccount.com',
  );

  /// Quem manda ids inventados não pode nos fazer buscar sem parar.
  static const _entreBuscas = Duration(minutes: 1);
  static const _entreFalhas = Duration(seconds: 10);
  static const _semPrazo = Duration(hours: 1);

  /// Nula se o Google não a tem. Falha só se não deu para saber.
  Future<Result<RSAPublicKey?>> buscar(String id) async {
    final agora = _relogio.agora();
    final vencidas = !(_valemAte?.isAfter(agora) ?? false);
    if (vencidas || !_chaves.containsKey(id)) {
      final ultima = _ultimaBusca;
      if (_buscando != null ||
          ultima == null ||
          agora.difference(ultima) >= (_buscou ? _entreBuscas : _entreFalhas)) {
        await (_buscando ??= _renovar().whenComplete(() => _buscando = null));
      }
    }
    // Com o Google fora do ar, a que já se tinha continua servindo
    final chave = _chaves[id];
    return chave == null && !_buscou
        ? const Erro(ContasIndisponiveis('as contas estão fora do ar'))
        : Ok(chave);
  }

  Future<void> _renovar() async {
    _ultimaBusca = _relogio.agora();
    _buscou = false;
    try {
      final r = await pedirForaComPrazo(
        _cliente,
        'GET',
        _endereco,
        prazo: const Duration(seconds: 5),
      );
      if (r.statusCode != 200) {
        _registrar('Contas: as chaves do Google responderam ${r.statusCode}');
        return;
      }
      _chaves = _ler(r.body);
      _valemAte = _relogio.agora().add(_prazo(r.headers['cache-control']));
      _buscou = true;
    } on Exception catch (e) {
      _registrar('Contas: chaves do Google, ${motivoDaFalha(e)}');
    }
  }

  static Map<String, RSAPublicKey> _ler(String corpo) {
    final chaves = <String, RSAPublicKey>{};
    if (jsonDecode(corpo) case {'keys': final List<Object?> lista}) {
      for (final item in lista) {
        if (item case {
          'kid': final String id,
          'kty': 'RSA',
          'n': final String n,
          'e': final String e,
        }) {
          chaves[id] = RSAPublicKey(_numero(n), _numero(e));
        }
      }
    }
    if (chaves.isEmpty) throw const FormatException('sem chaves');
    return chaves;
  }

  static BigInt _numero(String texto) =>
      lerBase64Url(texto)
          .fold(BigInt.zero, (total, b) => (total << 8) | BigInt.from(b));

  static Duration _prazo(String? cache) {
    final segundos = RegExp(r'max-age=(\d{1,9})').firstMatch(cache ?? '')?[1];
    return segundos == null
        ? _semPrazo
        : Duration(seconds: int.parse(segundos));
  }
}
