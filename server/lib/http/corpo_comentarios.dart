import 'package:shelf/shelf.dart';

import '../core/result.dart';
import '../domain/autor.dart';
import '../domain/comentario.dart';
import '../domain/texto_publico.dart';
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

Future<Result<TextoPublico>> lerTexto(Request pedido) async =>
    switch (await lerCorpo(pedido)) {
      Erro(:final falha) => Erro(falha),
      Ok(valor: final json) => lerTextoPublico(json['apelido'], json['texto']),
    };

Future<Result<T>> lerNome<T>(
  Request pedido,
  String campo,
  Map<String, T> valores,
) async {
  switch (await lerCorpo(pedido)) {
    case Erro(:final falha):
      return Erro(falha);
    case Ok(valor: final json):
      final valor = valores[json[campo]];
      return valor == null
          ? invalido('$campo deve ser um de: ${valores.keys.join(', ')}')
          : Ok(valor);
  }
}

Map<String, Object?> escreverComentario(Comentario c, Autor? autor) => {
  'id': c.id,
  'apelido': c.apelido,
  'texto': c.texto,
  'criadoEm': c.criadoEm.toUtc().toIso8601String(),
  'editadoEm': c.editadoEm?.toUtc().toIso8601String(),
  'meu': autor?.escreveu(c.autor) ?? false,
  'oculto': c.estado == EstadoDoComentario.oculto,
};
