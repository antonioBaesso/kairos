import 'package:shelf/shelf.dart';

import '../core/result.dart';
import 'corpo_json.dart';

/// A credencial do aparelho que a conta quer levar.
Future<Result<String>> lerAparelho(Request pedido) async =>
    switch (await lerCorpo(pedido)) {
      Erro(:final falha) => Erro(falha),
      Ok(valor: {'credencial': final String credencial})
          when credencial.length <= 200 =>
        Ok(credencial),
      Ok() => const Erro(PedidoInvalido('credencial deve ser a do aparelho')),
    };
