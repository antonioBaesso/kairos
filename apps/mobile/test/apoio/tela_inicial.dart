import 'dart:async';
import 'dart:convert';

import 'package:kairos/features/widget_inicial/domain/tela_inicial.dart';

final class TelaInicialFalsa implements TelaInicial {
  TelaInicialFalsa({this.pedido});

  /// O endereço com que o widget abriu o app.
  String? pedido;
  final _toques = StreamController<String>.broadcast(sync: true);
  final mostrados = <Map<String, Object?>>[];

  void tocar(String caminho) => _toques.add(caminho);

  List<Map<String, Object?>> get roteiros =>
      (mostrados.last['roteiros']! as List).cast();

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Future<String?> abertura() async {
    final caminho = pedido;
    pedido = null;
    return caminho;
  }

  @override
  Future<void> mostrar(String resumo) async =>
      mostrados.add(jsonDecode(resumo) as Map<String, Object?>);
}
