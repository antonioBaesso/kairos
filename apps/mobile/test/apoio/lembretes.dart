import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/lembretes/domain/lembrete.dart';

final class NotificadorFalso implements Notificador {
  NotificadorFalso({this.permite = true, this.aceita = true, this.pedido});

  /// A permissão do sistema, agora.
  bool permite;

  /// O que a pessoa responde quando o sistema pergunta.
  bool aceita;

  /// O endereço do aviso que abriu o app.
  String? pedido;
  int pedidos = 0;
  int ajustes = 0;
  bool quebra = false;
  final trocas = <List<Lembrete>>[];
  final _toques = StreamController<String>.broadcast(sync: true);

  void tocar(String caminho) => _toques.add(caminho);

  @override
  Stream<String> get toques => _toques.stream;

  @override
  Future<bool> permitido() async => permite;

  @override
  Future<bool> pedirPermissao() async {
    pedidos++;
    return permite = aceita;
  }

  @override
  Future<void> abrirAjustes() async => ajustes++;

  @override
  Future<bool> trocar(List<Lembrete> lembretes) async {
    trocas.add(lembretes);
    return !quebra;
  }

  @override
  Future<String?> abertura() async {
    final caminho = pedido;
    pedido = null;
    return caminho;
  }
}

final class LembretesFalsos implements RepositorioLembretes {
  LembretesFalsos({this.liga = true});

  bool liga;
  bool quebra = false;

  @override
  Future<bool> ligados() async => liga;

  @override
  Future<Result<void>> gravar({required bool ligados}) async {
    if (quebra) return Erro(FalhaLembretes());
    liga = ligados;
    return const Ok(null);
  }
}
