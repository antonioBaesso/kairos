import 'package:collection/collection.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/viagem.dart';

final repositorioViagensProvider = Provider<RepositorioViagens>(
  (ref) => throw StateError('repositorioViagensProvider precisa ser injetado'),
);

/// Chamado quando a pessoa guarda um lugar, para o app aprender com isso.
/// Ligado em `app/`.
final aoGuardarProvider = Provider<void Function(PontoInteresse)>(
  (ref) => (_) {},
);

/// Esconde os lugares que a pessoa proibiu, sem tirá-los da viagem.
/// Ligado em `app/`.
final filtroDasViagensProvider = Provider((ref) => const FiltroLugares());

final minhasViagensProvider = NotifierProvider<MinhasViagens, EstadoViagens>(
  MinhasViagens.new,
);

sealed class EstadoViagens {
  const EstadoViagens();
}

final class ViagensCarregando extends EstadoViagens {
  const ViagensCarregando();
}

final class ViagensIndisponiveis extends EstadoViagens {
  const ViagensIndisponiveis(this.falha);

  final Falha falha;
}

/// Da que começa antes para a que começa depois.
final class ViagensProntas extends EstadoViagens {
  const ViagensProntas(this.viagens);

  final List<Viagem> viagens;

  Viagem? comId(String id) => viagens.firstWhereOrNull((v) => v.id == id);
}

/// Só muda a tela depois de gravar: o que aparece está mesmo guardado.
final class MinhasViagens extends Notifier<EstadoViagens> {
  /// Uma gravação por vez, para uma não apagar a outra.
  Future<void> _fila = Future.value();
  Future<void> _leitura = Future.value();

  @override
  EstadoViagens build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _leitura = Future.microtask(_ler);
    return const ViagensCarregando();
  }

  /// Completa depois da leitura.
  Future<void> pronto() => _leitura;

  Future<void> tentarDeNovo() {
    state = const ViagensCarregando();
    return _leitura = _ler();
  }

  String novoId() =>
      '${ref.read(relogioProvider).agora().microsecondsSinceEpoch}';

  /// Cria a viagem ou troca a que tem o mesmo id, mantendo os lugares dela.
  Future<Result<void>> salvar(Viagem viagem) => _mudar((atuais) {
    final antes = atuais.firstWhereOrNull((v) => v.id == viagem.id);
    return [
      ...atuais.where((v) => v.id != viagem.id),
      antes == null ? viagem : viagem.comLugares(antes.lugares),
    ];
  });

  Future<Result<void>> apagar(String id) =>
      _mudar((atuais) => [...atuais.where((v) => v.id != id)]);

  Future<Result<void>> guardarLugar(String id, LugarGuardado lugar) async {
    final gravou = await _trocar(id, (v) => v.comLugar(lugar));
    if (ref.mounted && gravou is Ok) ref.read(aoGuardarProvider)(lugar.ponto);
    return gravou;
  }

  Future<Result<void>> tirarLugar(String id, PontoInteresse lugar) =>
      _trocar(id, (v) => v.semLugar(lugar));

  Future<Result<void>> _trocar(String id, Viagem Function(Viagem) troca) =>
      _mudar((atuais) => [for (final v in atuais) v.id == id ? troca(v) : v]);

  Future<Result<void>> _mudar(List<Viagem> Function(List<Viagem>) mudanca) {
    final resultado = _fila.then((_) async {
      final atual = state;
      if (atual is! ViagensProntas) {
        return Erro<void>(
          FalhaViagem(
            tr(
              "Your trips aren't available right now.",
              'Suas viagens não estão disponíveis agora.',
            ),
          ),
        );
      }
      final novas = _emOrdem(mudanca(atual.viagens));
      final gravou = await ref.read(repositorioViagensProvider).gravar(novas);
      if (ref.mounted && gravou is Ok) state = ViagensProntas(novas);
      return gravou;
    });
    // Uma gravação que quebrou não pode travar as próximas
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  Future<void> _ler() async {
    final lidas = await ref.read(repositorioViagensProvider).ler();
    if (!ref.mounted) return;
    state = switch (lidas) {
      Ok(:final valor) => ViagensProntas(_emOrdem(valor)),
      Erro(:final falha) => ViagensIndisponiveis(falha),
    };
  }

  static List<Viagem> _emOrdem(List<Viagem> viagens) => viagens.sorted((a, b) {
    final porData = compararDias(a.inicio, b.inicio);
    return porData != 0 ? porData : a.nome.compareTo(b.nome);
  });
}
