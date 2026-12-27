import 'dart:async';

import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/cidade.dart';
import '../domain/coordenada.dart';
import '../domain/localizacao.dart';

final servicoLocalizacaoProvider = Provider<ServicoLocalizacao>(
  (ref) => throw StateError('servicoLocalizacaoProvider precisa ser injetado'),
);

final localAtualProvider = NotifierProvider<LocalAtual, EstadoLocal>(
  LocalAtual.new,
);

/// De onde o mapa parte.
sealed class EstadoLocal {
  const EstadoLocal();
}

final class LocalProcurando extends EstadoLocal {
  const LocalProcurando();
}

/// Falta explicar o motivo antes de o sistema pedir a permissão.
final class LocalExplicarPermissao extends EstadoLocal {
  const LocalExplicarPermissao();
}

/// Sem localização: a pessoa escolhe uma cidade.
final class LocalEscolherCidade extends EstadoLocal {
  const LocalEscolherCidade(this.falha);

  /// Nula quando a pessoa preferiu escolher sem dar a permissão.
  final FalhaLocalizacao? falha;
}

final class LocalPronto extends EstadoLocal {
  const LocalPronto(this.centro, {this.cidade, this.falha});

  final Coordenada centro;

  /// Nula quando [centro] é onde a pessoa está.
  final Cidade? cidade;

  /// Presente quando não dá para seguir a pessoa: [centro] é a última posição.
  final FalhaLocalizacao? falha;
}

FalhaLocalizacao get _gpsDesligado => FalhaLocalizacao(
  MotivoSemLocalizacao.gpsDesligado,
  tr(
    'Location is turned off on this device.',
    'A localização do aparelho está desligada.',
  ),
);

FalhaLocalizacao get _negadaParaSempre => FalhaLocalizacao(
  MotivoSemLocalizacao.negadaParaSempre,
  tr(
    'Location permission is blocked in the device settings.',
    'A permissão de localização está bloqueada nos ajustes do aparelho.',
  ),
);

final class LocalAtual extends Notifier<EstadoLocal> {
  /// Muda a cada pedido, para descartar resposta que chegou tarde.
  int _pedido = 0;
  bool _foiAosAjustes = false;
  static const _tentarSeguir = Duration(seconds: 15);

  StreamSubscription<Result<Coordenada>>? _passos;
  Timer? _espera;

  @override
  EstadoLocal build() {
    ref
      ..listen(appVisivelProvider, (_, visivel) {
        visivel ? _seguir() : _pararDeSeguir();
      })
      ..onDispose(_pararDeSeguir);
    // O estado inicial precisa existir antes de a procura mudá-lo
    Future.microtask(irParaOndeEstou);
    return const LocalProcurando();
  }

  Future<void> irParaOndeEstou() => _procurar((servico) => servico.permissao());

  /// Chamado depois da explicação: mostra o pedido do sistema.
  Future<void> permitir() => _procurar((servico) async {
    final permissao = await servico.pedirPermissao();
    return permissao == PermissaoLocalizacao.naoConcedida ? null : permissao;
  });

  /// Leva aos ajustes que resolvem o problema atual.
  Future<void> abrirAjustes() async {
    final estado = state;
    final motivo = estado is LocalEscolherCidade ? estado.falha?.motivo : null;
    final servico = ref.read(servicoLocalizacaoProvider);
    if (motivo == MotivoSemLocalizacao.gpsDesligado) {
      await servico.abrirAjustesDeLocalizacao();
    } else if (motivo == MotivoSemLocalizacao.negadaParaSempre) {
      _foiAosAjustes = true;
      await servico.abrirAjustesDoApp();
    }
  }

  /// Ao voltar ao app, confere se o que impedia a localização mudou.
  Future<void> conferirAjustes() async {
    final estado = state;
    final motivo = estado is LocalEscolherCidade ? estado.falha?.motivo : null;
    if (motivo == null) return;
    final servico = ref.read(servicoLocalizacaoProvider);
    final pedido = _pedido;
    final ligado = await servico.gpsLigado();
    final permissao = await servico.permissao();
    if (!ref.mounted || pedido != _pedido) return;

    if (!ligado) {
      state = LocalEscolherCidade(_gpsDesligado);
    } else if (permissao == PermissaoLocalizacao.concedida) {
      await irParaOndeEstou();
    } else if (permissao == PermissaoLocalizacao.negadaParaSempre) {
      state = LocalEscolherCidade(_negadaParaSempre);
    } else if (motivo == MotivoSemLocalizacao.gpsDesligado ||
        // O Android só informa o bloqueio na resposta a um pedido
        (motivo == MotivoSemLocalizacao.negadaParaSempre && _foiAosAjustes)) {
      _foiAosAjustes = false;
      state = const LocalExplicarPermissao();
    }
  }

  void preferirCidade() {
    _pedido++;
    _pararDeSeguir();
    state = const LocalEscolherCidade(null);
  }

  void escolherCidade(Cidade cidade) {
    _pedido++;
    _pararDeSeguir();
    state = LocalPronto(cidade.centro, cidade: cidade);
  }

  /// [obterPermissao] devolve nulo quando a pessoa acabou de negar.
  Future<void> _procurar(
    Future<PermissaoLocalizacao?> Function(ServicoLocalizacao) obterPermissao,
  ) async {
    final pedido = ++_pedido;
    final servico = ref.read(servicoLocalizacaoProvider);
    _pararDeSeguir();
    state = const LocalProcurando();
    final novo = await _descobrir(servico, obterPermissao);
    if (!ref.mounted || pedido != _pedido) return;
    state = novo;
    _seguir();
  }

  /// Acompanha a pessoa enquanto o mapa mostra onde ela está.
  void _seguir() {
    _pararDeSeguir();
    if (!_ondeEstou || !ref.read(appVisivelProvider)) return;
    _passos = ref.read(servicoLocalizacaoProvider).acompanhar().listen(
      (passo) {
        final antes = state;
        if (antes is! LocalPronto) return;
        state = switch (passo) {
          Ok(:final valor) => LocalPronto(valor),
          Erro(:final falha) => LocalPronto(
            antes.centro,
            falha: _comMotivo(falha),
          ),
        };
      },
      // A localização pode voltar sem o app sair da tela
      onDone: () => _espera = Timer(_tentarSeguir, _seguir),
    );
  }

  static FalhaLocalizacao _comMotivo(Falha falha) => falha is FalhaLocalizacao
      ? falha
      : FalhaLocalizacao(MotivoSemLocalizacao.semSinal, falha.mensagem);

  void _pararDeSeguir() {
    _passos?.cancel();
    _passos = null;
    _espera?.cancel();
  }

  bool get _ondeEstou => switch (state) {
    LocalPronto(:final cidade) => cidade == null,
    _ => false,
  };

  Future<EstadoLocal> _descobrir(
    ServicoLocalizacao servico,
    Future<PermissaoLocalizacao?> Function(ServicoLocalizacao) obterPermissao,
  ) async {
    if (!await servico.gpsLigado()) {
      return LocalEscolherCidade(_gpsDesligado);
    }
    switch (await obterPermissao(servico)) {
      case null:
        return LocalEscolherCidade(
          FalhaLocalizacao(
            MotivoSemLocalizacao.negada,
            tr(
              "Without permission, we can't show what is near you.",
              'Sem a permissão, não dá para mostrar o que está perto de você.',
            ),
          ),
        );
      case PermissaoLocalizacao.naoConcedida:
        return const LocalExplicarPermissao();
      case PermissaoLocalizacao.negadaParaSempre:
        return LocalEscolherCidade(_negadaParaSempre);
      case PermissaoLocalizacao.concedida:
        return switch (await servico.posicaoAtual()) {
          Ok(:final valor) => LocalPronto(valor),
          Erro(:final falha) => LocalEscolherCidade(_comMotivo(falha)),
        };
    }
  }
}
