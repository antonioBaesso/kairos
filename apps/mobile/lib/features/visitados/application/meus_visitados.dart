import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/relogio.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/visita.dart';

final repositorioVisitadosProvider = Provider<RepositorioVisitados>(
  (ref) =>
      throw StateError('repositorioVisitadosProvider precisa ser injetado'),
);

/// O que o histórico precisa saber do resto do app.
typedef ContextoVisitados = ({FiltroLugares filtro, bool demonstracao});

/// Ligado em `app/`.
final contextoVisitadosProvider = Provider<ContextoVisitados>(
  (ref) => throw StateError('contextoVisitadosProvider precisa ser injetado'),
);

final meusVisitadosProvider = NotifierProvider<MeusVisitados, EstadoVisitados>(
  MeusVisitados.new,
);

/// As que a tela pode mostrar. Nulo enquanto não dá para saber.
final visitasVisiveisProvider = Provider<List<Visita>?>((ref) {
  final estado = ref.watch(meusVisitadosProvider);
  if (estado is! VisitadosProntos) return null;
  final (:filtro, :demonstracao) = ref.watch(contextoVisitadosProvider);
  return visitasVisiveis(
    estado.todas,
    filtro: filtro,
    demonstracao: demonstracao,
  );
});

sealed class EstadoVisitados {
  const EstadoVisitados();
}

final class VisitadosCarregando extends EstadoVisitados {
  const VisitadosCarregando();
}

final class VisitadosIndisponiveis extends EstadoVisitados {
  const VisitadosIndisponiveis(this.falha);

  final Falha falha;
}

final class VisitadosProntos extends EstadoVisitados {
  const VisitadosProntos(this.todas);

  /// Inclui as escondidas. Para mostrar, use [visitasVisiveisProvider].
  final List<Visita> todas;

  Visita? de(ChaveLugar chave) =>
      todas.where((v) => v.chave == chave).firstOrNull;
}

/// Só muda a tela depois de gravar: o que aparece está mesmo guardado.
final class MeusVisitados extends Notifier<EstadoVisitados> {
  /// Uma mudança por vez, depois da leitura, para uma não apagar a outra.
  Future<void> _fila = Future.value();

  @override
  EstadoVisitados build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _fila = Future.microtask(_ler);
    return const VisitadosCarregando();
  }

  /// Completa depois da leitura e das mudanças em andamento.
  Future<void> pronto() => _fila;

  Future<void> tentarDeNovo() {
    state = const VisitadosCarregando();
    return _fila = _fila.then((_) => _ler());
  }

  /// Marcar de novo não muda a data nem duplica.
  Future<Result<void>> marcar(PontoInteresse lugar, {required bool ficticio}) {
    final nova = Visita(
      lugar,
      ficticio: ficticio,
      marcada: ref.read(relogioProvider).agora(),
    );
    return _mudar(
      (atuais) =>
          atuais.any((v) => v.chave == nova.chave) ? atuais : [...atuais, nova],
    );
  }

  Future<Result<void>> tirar(ChaveLugar chave) =>
      _mudar((atuais) => [...atuais.where((v) => v.chave != chave)]);

  /// Também as que a tela esconde.
  Future<Result<void>> apagarTudo() => _mudar((_) => const []);

  Future<Result<void>> _mudar(List<Visita> Function(List<Visita>) mudanca) {
    final resultado = _fila.then((_) async {
      final antes = state;
      // Sem ter lido, gravar apagaria o que está no aparelho
      if (antes is! VisitadosProntos) {
        return Erro<void>(switch (antes) {
          VisitadosIndisponiveis(:final falha) => falha,
          _ => FalhaVisitados(
            tr(
              "Your visited places aren't available right now.",
              'Seus lugares visitados não estão disponíveis agora.',
            ),
          ),
        });
      }
      final novas = mudanca(antes.todas);
      final gravou = await ref.read(repositorioVisitadosProvider).gravar(novas);
      if (gravou is Ok && ref.mounted) state = VisitadosProntos(novas);
      return gravou;
    });
    // Uma gravação que quebrou não pode travar as próximas
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  Future<void> _ler() async {
    final lidas = await ref.read(repositorioVisitadosProvider).ler();
    if (!ref.mounted) return;
    state = switch (lidas) {
      Ok(:final valor) => VisitadosProntos(valor),
      Erro(:final falha) => VisitadosIndisponiveis(falha),
    };
  }
}
