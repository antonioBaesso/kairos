import 'package:kairos/core/result.dart';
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
  const LocalPronto(this.centro, {this.cidade});

  final Coordenada centro;

  /// Nula quando [centro] é onde a pessoa está.
  final Cidade? cidade;
}

const _gpsDesligado = FalhaLocalizacao(
  MotivoSemLocalizacao.gpsDesligado,
  'A localização do aparelho está desligada.',
);

const _negadaParaSempre = FalhaLocalizacao(
  MotivoSemLocalizacao.negadaParaSempre,
  'A permissão de localização está bloqueada nos ajustes do aparelho.',
);

final class LocalAtual extends Notifier<EstadoLocal> {
  /// Muda a cada pedido, para descartar resposta que chegou tarde.
  int _pedido = 0;
  bool _foiAosAjustes = false;

  @override
  EstadoLocal build() {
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
      state = const LocalEscolherCidade(_gpsDesligado);
    } else if (permissao == PermissaoLocalizacao.concedida) {
      await irParaOndeEstou();
    } else if (permissao == PermissaoLocalizacao.negadaParaSempre) {
      state = const LocalEscolherCidade(_negadaParaSempre);
    } else if (motivo == MotivoSemLocalizacao.gpsDesligado ||
        // O Android só informa o bloqueio na resposta a um pedido
        (motivo == MotivoSemLocalizacao.negadaParaSempre && _foiAosAjustes)) {
      _foiAosAjustes = false;
      state = const LocalExplicarPermissao();
    }
  }

  void preferirCidade() {
    _pedido++;
    state = const LocalEscolherCidade(null);
  }

  void escolherCidade(Cidade cidade) {
    _pedido++;
    state = LocalPronto(cidade.centro, cidade: cidade);
  }

  /// [obterPermissao] devolve nulo quando a pessoa acabou de negar.
  Future<void> _procurar(
    Future<PermissaoLocalizacao?> Function(ServicoLocalizacao) obterPermissao,
  ) async {
    final pedido = ++_pedido;
    final servico = ref.read(servicoLocalizacaoProvider);
    state = const LocalProcurando();
    final novo = await _descobrir(servico, obterPermissao);
    if (ref.mounted && pedido == _pedido) state = novo;
  }

  Future<EstadoLocal> _descobrir(
    ServicoLocalizacao servico,
    Future<PermissaoLocalizacao?> Function(ServicoLocalizacao) obterPermissao,
  ) async {
    if (!await servico.gpsLigado()) {
      return const LocalEscolherCidade(_gpsDesligado);
    }
    switch (await obterPermissao(servico)) {
      case null:
        return const LocalEscolherCidade(
          FalhaLocalizacao(
            MotivoSemLocalizacao.negada,
            'Sem a permissão, não dá para mostrar o que está perto de você.',
          ),
        );
      case PermissaoLocalizacao.naoConcedida:
        return const LocalExplicarPermissao();
      case PermissaoLocalizacao.negadaParaSempre:
        return const LocalEscolherCidade(_negadaParaSempre);
      case PermissaoLocalizacao.concedida:
        return switch (await servico.posicaoAtual()) {
          Ok(:final valor) => LocalPronto(valor),
          Erro(falha: final FalhaLocalizacao falha) => LocalEscolherCidade(
            falha,
          ),
          Erro(:final falha) => LocalEscolherCidade(
            FalhaLocalizacao(MotivoSemLocalizacao.semSinal, falha.mensagem),
          ),
        };
    }
  }
}
