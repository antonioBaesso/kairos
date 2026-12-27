import 'dart:async';

import 'package:kairos/core/aleatorio.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/core/visibilidade.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/coordenada.dart';
import '../domain/lugares_proximos.dart';
import 'espera_crescente.dart';
import 'local_atual.dart';

final repositorioLugaresProvider = Provider<RepositorioLugares>(
  (ref) => throw StateError('repositorioLugaresProvider precisa ser injetado'),
);

final lugaresNoMapaProvider = NotifierProvider<LugaresNoMapa, EstadoLugares>(
  LugaresNoMapa.new,
);

sealed class EstadoLugares {
  const EstadoLugares();
}

final class LugaresCarregando extends EstadoLugares {
  const LugaresCarregando();
}

final class LugaresProntos extends EstadoLugares {
  const LugaresProntos(this.dados, {this.aviso});

  final LugaresProximos dados;

  /// Por que [dados] pode estar desatualizado. Nulo com tudo em dia.
  final Falha? aviso;
}

final class LugaresIndisponiveis extends EstadoLugares {
  const LugaresIndisponiveis(this.falha);

  final Falha falha;
}

/// Lugares em volta do centro do mapa, sempre em dia.
///
/// Recebe as mudanças por uma conexão aberta. Se ela cai, reconecta com espera
/// crescente; se não volta, consulta de tempos em tempos enquanto tenta.
final class LugaresNoMapa extends Notifier<EstadoLugares> {
  /// Quanto a pessoa anda antes de valer outra busca.
  static const _passo = 300.0;

  /// Além disto a lista anterior não serve nem enquanto a nova não chega.
  static const _outraRegiao = 3000.0;
  static const _falhasAteConsultar = 3;
  static const _entreConsultas = Duration(seconds: 30);

  /// Onde foi feita a última busca.
  Coordenada? _centro;
  int _falhas = 0;

  StreamSubscription<Result<NovidadeLugares>>? _escuta;
  Timer? _reconexao;
  Timer? _consultas;

  /// Muda a cada recomeço.
  int _vez = 0;

  /// Diferença entre o relógio do servidor e o do aparelho. Sem ela, a hora da
  /// atualização saltaria num aparelho fora de hora.
  Duration _adiantado = Duration.zero;

  @override
  EstadoLugares build() {
    final centro = localAtualProvider.select(
      (l) => l is LocalPronto ? l.centro : null,
    );
    ref
      ..listen(centro, (_, novo) => _mudarCentro(novo))
      ..listen(appVisivelProvider, (_, visivel) {
        visivel ? _recomecar() : _parar();
      })
      ..onDispose(_parar);
    _centro = ref.read(centro);
    _falhas = 0;
    // O estado inicial precisa existir antes de a busca mudá-lo
    final vez = _vez;
    Future.microtask(() {
      if (vez == _vez) _recomecar();
    });
    return const LugaresCarregando();
  }

  void tentarDeNovo() => ref.invalidateSelf();

  void _mudarCentro(Coordenada? novo) {
    final andou = novo == null
        ? double.infinity
        : _centro?.distanciaAte(novo) ?? double.infinity;
    if (andou < _passo) return;
    _centro = novo;
    _falhas = 0;
    if (andou > _outraRegiao) state = const LugaresCarregando();
    _recomecar();
  }

  void _parar() {
    _vez++;
    _escuta?.cancel();
    _reconexao?.cancel();
    _pararConsultas();
  }

  void _recomecar() {
    _parar();
    _conectar();
  }

  void _conectar() {
    final centro = _centro;
    if (centro == null || !ref.read(appVisivelProvider)) return;
    Falha? falha;
    _escuta = ref.read(repositorioLugaresProvider).acompanhar(centro).listen((
      resposta,
    ) {
      switch (resposta) {
        case Ok(:final valor):
          _receber(valor);
        case Erro(falha: final f):
          falha = f;
      }
    }, onDone: () => _caiu(falha));
  }

  void _receber(NovidadeLugares novidade) {
    _pararConsultas();
    // A lista chega logo ao conectar: sozinha, não prova que a conexão dura
    if (novidade is! ListaCompleta) _falhas = 0;
    final atual = _dados;
    final agora = ref.read(relogioProvider).agora();
    final novos = switch (novidade) {
      ListaCompleta(:final dados) => dados,
      final LugaresMudaram m => atual?.com(m),
      NadaMudou() => atual?.conferidos(agora.add(_adiantado)),
    };
    if (novos == null) return;
    _adiantado = novos.atualizadoEm.difference(agora);
    state = LugaresProntos(novos);
  }

  /// [falha] é nula quando o servidor encerrou a conexão normalmente.
  void _caiu(Falha? falha) {
    _falhas++;
    _reconexao = Timer(
      esperaCrescente(_falhas, ref.read(aleatorioProvider)),
      _conectar,
    );
    if (_consultas != null) return;
    final dados = _dados;
    if (dados == null || _falhas >= _falhasAteConsultar) {
      _consultas = Timer.periodic(_entreConsultas, (_) => _consultar());
      _consultar();
    } else if (falha != null) {
      state = LugaresProntos(dados, aviso: falha);
    }
  }

  Future<void> _consultar() async {
    final consultas = _consultas;
    final centro = _centro;
    if (centro == null) return;
    final resposta = await ref.read(repositorioLugaresProvider).buscar(centro);
    // Descarta se o centro mudou ou se a conexão voltou nesse meio-tempo
    if (!identical(consultas, _consultas)) return;
    final dados = _dados;
    state = switch (resposta) {
      Ok(:final valor) => LugaresProntos(valor),
      Erro(:final falha) when dados != null => LugaresProntos(
        dados,
        aviso: falha,
      ),
      Erro(:final falha) => LugaresIndisponiveis(falha),
    };
  }

  void _pararConsultas() {
    _consultas?.cancel();
    _consultas = null;
  }

  LugaresProximos? get _dados => switch (state) {
    LugaresProntos(:final dados) => dados,
    _ => null,
  };
}
