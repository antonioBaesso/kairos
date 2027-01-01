import 'dart:async';

import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/servico_de_voz.dart';

final servicoDeVozProvider = Provider<ServicoDeVoz>(
  (ref) => throw StateError('servicoDeVozProvider precisa ser injetado'),
);

/// A pessoa já disse não ao pedido do sistema: não se pede de novo a cada
/// toque. Vale até o app fechar.
final recusouMicrofoneProvider = NotifierProvider<RecusouMicrofone, bool>(
  RecusouMicrofone.new,
);

final class RecusouMicrofone extends Notifier<bool> {
  @override
  bool build() => false;

  void mudar({required bool recusou}) => state = recusou;
}

/// Uma captura por vez. Acaba, sem gravar mais nada, quando a folha fecha.
final ditadoProvider = NotifierProvider.autoDispose
    .family<Ditado, EstadoDitado, UsoDaVoz>(Ditado.new);

sealed class EstadoDitado {
  const EstadoDitado();
}

final class DitadoPreparando extends EstadoDitado {
  const DitadoPreparando();
}

/// Antes do pedido do sistema, o app explica para que serve o microfone.
final class DitadoExplicando extends EstadoDitado {
  const DitadoExplicando();
}

final class DitadoOuvindo extends EstadoDitado {
  const DitadoOuvindo(this.texto, {this.parando = false});

  /// O que já foi reconhecido.
  final String texto;

  /// A pessoa tocou em parar, e falta o fim do texto.
  final bool parando;
}

final class DitadoPronto extends EstadoDitado {
  const DitadoPronto(this.texto);

  final String texto;
}

final class DitadoFalhou extends EstadoDitado {
  const DitadoFalhou(this.falha);

  final Falha falha;
}

/// O app saiu da tela: nada do que foi dito é usado.
final class DitadoInterrompido extends EstadoDitado {
  const DitadoInterrompido();
}

final class Ditado extends Notifier<EstadoDitado> {
  Ditado(this.uso);

  final UsoDaVoz uso;
  StreamSubscription<Result<String>>? _escuta;

  /// Muda a cada recomeço, para uma resposta atrasada não ligar o microfone.
  int _vez = 0;

  ServicoDeVoz get _servico => ref.read(servicoDeVozProvider);

  @override
  EstadoDitado build() {
    ref
      ..onDispose(_encerrar)
      ..listen(appVisivelProvider, (_, visivel) {
        if (!visivel) _interromper();
      });
    // O estado inicial precisa existir antes de mudar
    Future.microtask(comecar);
    return const DitadoPreparando();
  }

  Future<void> comecar() async {
    if (!ref.mounted) return;
    _encerrar();
    final vez = _vez;
    state = const DitadoPreparando();
    final tem = await _servico.temPermissao();
    if (!_vale(vez)) return;
    if (tem) return _ouvir(vez);
    state = ref.read(recusouMicrofoneProvider)
        ? DitadoFalhou(FalhaVoz(MotivoSemVoz.semPermissao))
        : const DitadoExplicando();
  }

  /// A pessoa leu a explicação. Aqui o sistema pode mostrar o pedido dele.
  Future<void> continuar() async {
    if (state is! DitadoExplicando) return;
    state = const DitadoPreparando();
    await _ouvir(_vez);
  }

  Future<void> _ouvir(int vez) async {
    final pronto = await _servico.preparar();
    if (!ref.mounted) return;
    final semPermissao =
        pronto is Erro<void> &&
        pronto.falha is FalhaVoz &&
        (pronto.falha as FalhaVoz).motivo == MotivoSemVoz.semPermissao;
    ref.read(recusouMicrofoneProvider.notifier).mudar(recusou: semPermissao);
    if (!_vale(vez)) return;
    if (pronto case Erro(:final falha)) {
      state = DitadoFalhou(falha);
      return;
    }
    state = const DitadoOuvindo('');
    _escuta = _servico
        .ouvir(idiomaAtual, uso)
        .listen(_recebeu, onDone: () => _terminou(null));
  }

  void _recebeu(Result<String> r) {
    final antes = state;
    if (antes is! DitadoOuvindo) return;
    switch (r) {
      case Ok(valor: final texto):
        state = DitadoOuvindo(texto, parando: antes.parando);
      case Erro(:final falha):
        _terminou(falha);
    }
  }

  void _terminou(Falha? falha) {
    final antes = state;
    if (antes is! DitadoOuvindo) return;
    _encerrar();
    final texto = antes.texto.trim();
    final nadaOuvido =
        falha == null ||
        falha is FalhaVoz && falha.motivo == MotivoSemVoz.nadaOuvido;
    state = nadaOuvido && texto.isNotEmpty
        ? DitadoPronto(texto)
        : DitadoFalhou(falha ?? FalhaVoz(MotivoSemVoz.nadaOuvido));
  }

  /// Aceita o que foi dito até aqui.
  Future<void> parar() async {
    if (state case DitadoOuvindo(:final texto, parando: false)) {
      state = DitadoOuvindo(texto, parando: true);
      await _servico.parar();
    }
  }

  void _interromper() {
    if (state is DitadoOuvindo || state is DitadoPreparando) {
      _encerrar();
      state = const DitadoInterrompido();
    }
  }

  Future<void> abrirAjustes() => _servico.abrirAjustes();

  bool _vale(int vez) => ref.mounted && vez == _vez;

  void _encerrar() {
    _vez++;
    unawaited(_escuta?.cancel());
    _escuta = null;
  }
}
