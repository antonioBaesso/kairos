import 'package:http/http.dart' as http;

/// Diz às fontes públicas como falar com quem mantém o servidor.
///
/// A Wikimedia aceita 10 pedidos por minuto de quem não se identifica e 200 de
/// quem traz um endereço ou e-mail no `user-agent`.
final class ClienteIdentificado extends http.BaseClient {
  ClienteIdentificado(this._cliente, this._contato);

  final http.Client _cliente;
  final String _contato;

  /// Nulo se [contato] não for um endereço web nem um e-mail.
  static ClienteIdentificado? criar(http.Client cliente, String contato) =>
      RegExp(r'^(https?://|[^\s@()]+@)[^\s@()]{3,200}$').hasMatch(contato)
      ? ClienteIdentificado(cliente, contato)
      : null;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final agente = request.headers['user-agent'];
    // Quem recebe uma chave já sabe de quem é o pedido
    if (agente != null && !request.headers.containsKey('authorization')) {
      request.headers['user-agent'] = '$agente ($_contato)';
    }
    return _cliente.send(request);
  }

  @override
  void close() => _cliente.close();
}
