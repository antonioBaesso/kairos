import 'dart:async';

import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/voz/domain/servico_de_voz.dart';

final class VozFalsa implements ServicoDeVoz {
  VozFalsa({this.permitida = true});

  bool permitida;

  /// O que a pessoa responde ao pedido do sistema.
  bool aceita = true;

  /// Presente quando o aparelho não consegue reconhecer.
  MotivoSemVoz? problema;

  /// Quando existe, a preparação só termina depois de completado.
  Completer<void>? espera;
  int pedidos = 0;
  int ajustes = 0;
  int paradas = 0;
  int canceladas = 0;
  final ouviu = <(Idioma, UsoDaVoz)>[];
  StreamController<Result<String>>? _saida;

  bool get gravando => _saida != null;

  @override
  Future<bool> temPermissao() async => permitida;

  @override
  Future<Result<void>> preparar() async {
    if (!permitida) {
      pedidos++;
      permitida = aceita;
    }
    await espera?.future;
    if (!permitida) return Erro(FalhaVoz(MotivoSemVoz.semPermissao));
    if (problema case final p?) return Erro(FalhaVoz(p));
    return const Ok(null);
  }

  @override
  Stream<Result<String>> ouvir(Idioma idioma, UsoDaVoz uso) {
    ouviu.add((idioma, uso));
    final saida = _saida = StreamController();
    saida.onCancel = () {
      if (identical(_saida, saida)) {
        _saida = null;
        canceladas++;
      }
    };
    return saida.stream;
  }

  void dizer(String texto) => _saida!.add(Ok(texto));

  /// O sistema avisa que acabou.
  void terminar() {
    final saida = _saida!;
    _saida = null;
    unawaited(saida.close());
  }

  void falhar(MotivoSemVoz motivo) {
    _saida!.add(Erro(FalhaVoz(motivo)));
    terminar();
  }

  @override
  Future<void> parar() async => paradas++;

  @override
  Future<void> abrirAjustes() async => ajustes++;
}
