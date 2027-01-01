import 'dart:async';

import 'package:kairos/core/result.dart';

import '../domain/autenticacao.dart';
import '../domain/conta.dart';

/// Contas de mentira, só na memória: para a demonstração e para os testes.
/// Nada sai do aparelho, e tudo some quando o app fecha.
final class AutenticacaoFalsa implements Autenticacao {
  AutenticacaoFalsa({this.confirmaSozinha = false});

  /// Na demonstração não há e-mail para abrir: conferir já confirma.
  final bool confirmaSozinha;

  final _contas = <String, ({String id, String senha, bool verificado})>{};
  final _mudancas = StreamController<Conta?>.broadcast();
  int _criadas = 0;
  String? _email;
  bool _senhaConfirmada = false;

  /// Presente quando nada funciona.
  MotivoSemConta? motivo;

  /// Segura as respostas até completar.
  Completer<void>? espera;

  /// Os pedidos feitos, sem e-mail nem senha.
  final pedidos = <String>[];

  /// Como se a pessoa abrisse o link que chegou no e-mail.
  void abrirLinkDeVerificacao(String email) {
    final c = _contas[normalizarEmail(email)]!;
    _contas[normalizarEmail(email)] = (
      id: c.id,
      senha: c.senha,
      verificado: true,
    );
  }

  @override
  bool get disponivel => true;

  /// O que o provedor contou ao app pela última vez.
  Conta? _atual;

  @override
  Stream<Conta?> get sessao => Stream.multi((ouvinte) {
    ouvinte.add(_atual);
    final mudancas = _mudancas.stream.listen(ouvinte.add);
    ouvinte.onCancel = mudancas.cancel;
  });

  void _contar() {
    final c = _contas[_email];
    _atual = c == null
        ? null
        : Conta(id: c.id, email: _email!, verificado: c.verificado);
    _mudancas.add(_atual);
  }

  Future<Result<T>> _responder<T>(
    String pedido,
    Result<T> Function() fazer,
  ) async {
    pedidos.add(pedido);
    await espera?.future;
    final motivo = this.motivo;
    return motivo == null ? fazer() : _erro(motivo);
  }

  static Erro<T> _erro<T>(MotivoSemConta motivo) => Erro(FalhaConta(motivo));

  /// Falha se ninguém entrou.
  Future<Result<T>> _naConta<T>(String pedido, Result<T> Function() fazer) =>
      _responder(
        pedido,
        () => _email == null ? _erro(MotivoSemConta.sessaoExpirada) : fazer(),
      );

  @override
  Future<Result<Conta>> criar(String email, String senha) =>
      _responder('criar', () {
        final dono = normalizarEmail(email);
        if (!pareceEmail(dono)) return _erro(MotivoSemConta.emailInvalido);
        if (!senhaCabe(senha)) return _erro(MotivoSemConta.senhaFraca);
        if (_contas.containsKey(dono)) return _erro(MotivoSemConta.emailEmUso);
        _contas[dono] = (
          id: 'conta-${++_criadas}',
          senha: senha,
          verificado: false,
        );
        return _entrarEm(dono);
      });

  @override
  Future<Result<Conta>> entrar(String email, String senha) =>
      _responder('entrar', () {
        final dono = normalizarEmail(email);
        return _contas[dono]?.senha == senha
            ? _entrarEm(dono)
            : _erro(MotivoSemConta.credencialInvalida);
      });

  Result<Conta> _entrarEm(String dono) {
    _email = dono;
    _senhaConfirmada = false;
    _contar();
    return Ok(_atual!);
  }

  @override
  Future<Result<void>> sair() => _responder('sair', () {
    _email = null;
    _contar();
    return const Ok(null);
  });

  @override
  Future<Result<void>> recuperarSenha(String email) =>
      _responder('recuperarSenha', () => const Ok(null));

  @override
  Future<Result<void>> reenviarVerificacao() =>
      _naConta('reenviarVerificacao', () => const Ok(null));

  @override
  Future<Result<Conta?>> atualizar() => _responder('atualizar', () {
    if (_email case final dono? when confirmaSozinha) {
      abrirLinkDeVerificacao(dono);
    }
    _contar();
    return Ok(_atual);
  });

  @override
  Future<Result<String>> token({bool novo = false}) => _naConta(
    novo ? 'token novo' : 'token',
    () => Ok('token-de-${_contas[_email]!.id}'),
  );

  @override
  Future<Result<void>> confirmarSenha(String senha) =>
      _naConta('confirmarSenha', () {
        if (_contas[_email]!.senha != senha) {
          return _erro(MotivoSemConta.credencialInvalida);
        }
        _senhaConfirmada = true;
        return const Ok(null);
      });

  @override
  Future<Result<void>> excluir() => _naConta('excluir', () {
    if (!_senhaConfirmada) return _erro(MotivoSemConta.sessaoExpirada);
    _contas.remove(_email);
    _email = null;
    _contar();
    return const Ok(null);
  });
}
