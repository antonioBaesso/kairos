import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/tela_inicial.dart';

/// O outro lado está em `MainActivity.kt`. Um pacote pronto traria permissões
/// que o widget não precisa.
final class TelaInicialDoSistema implements TelaInicial {
  TelaInicialDoSistema() {
    _canal.setMethodCallHandler((chamada) async {
      if (chamada case MethodCall(
        method: 'abrir',
        arguments: final String caminho,
      )) {
        _toques.add(caminho);
      }
    });
  }

  static const _canal = MethodChannel('kairos/widget');
  final _toques = StreamController<String>.broadcast();

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Future<void> mostrar(String resumo) => _chamar('mostrar', resumo);

  @override
  Future<String?> abertura() => _chamar('abertura');

  Future<String?> _chamar(String metodo, [Object? valor]) async {
    try {
      return await _canal.invokeMethod<String>(metodo, valor);
    } on MissingPluginException {
      // Este sistema não tem o widget
      return null;
    } on PlatformException {
      return null;
    }
  }
}
