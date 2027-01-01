/// Endereços das telas. As rotas são montadas em `app/`.
abstract final class Caminhos {
  static const mapa = '/';
  static const explorar = '/explorar';
  static const assistente = '/assistente';
  static const configuracoes = '/configuracoes';
  static const conta = '/conta';
  static const entrar = '/conta/entrar';
  static const criarConta = '/conta/criar';
  static const recuperarSenha = '/conta/senha';
  static const excluirConta = '/conta/excluir';
  static const memoria = '/memoria';
  static const favoritos = '/favoritos';
  static const roteiros = '/roteiros';
  static const visitados = '/visitados';
  static const viagens = '/viagens';
  static const novaViagem = '/viagens/nova';

  static String roteiro(String id) => '/roteiros/$id';
  static String viagem(String id) => '/viagens/$id';
  static String editarViagem(String id) => '/viagens/$id/editar';
}
