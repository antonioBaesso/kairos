/// Endereços das telas. As rotas são montadas em `app/`.
abstract final class Caminhos {
  static const mapa = '/';
  static const explorar = '/explorar';
  static const assistente = '/assistente';
  static const configuracoes = '/configuracoes';
  static const memoria = '/memoria';
  static const favoritos = '/favoritos';
  static const viagens = '/viagens';
  static const novaViagem = '/viagens/nova';

  static String viagem(String id) => '/viagens/$id';
  static String editarViagem(String id) => '/viagens/$id/editar';
}
