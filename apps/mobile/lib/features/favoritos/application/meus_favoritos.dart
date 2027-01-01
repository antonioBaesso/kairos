import 'package:kairos/core/idioma.dart';
import 'package:kairos/core/result.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/filtro_lugares.dart';
import 'package:kairos/features/mapa/domain/identidade.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/favorito.dart';

final repositorioFavoritosProvider = Provider<RepositorioFavoritos>(
  (ref) =>
      throw StateError('repositorioFavoritosProvider precisa ser injetado'),
);

/// O que os favoritos precisam saber do resto do app.
typedef ContextoFavoritos = ({
  FiltroLugares filtro,
  bool demonstracao,

  /// De onde medir a distância. Nulo sem localização nem cidade escolhida.
  Coordenada? centro,
});

/// Ligado em `app/`.
final contextoFavoritosProvider = Provider<ContextoFavoritos>(
  (ref) => throw StateError('contextoFavoritosProvider precisa ser injetado'),
);

final meusFavoritosProvider = NotifierProvider<MeusFavoritos, EstadoFavoritos>(
  MeusFavoritos.new,
);

/// Os que a tela pode mostrar e contar. Nulo enquanto não dá para saber.
final favoritosVisiveisProvider = Provider<List<Favorito>?>((ref) {
  final estado = ref.watch(meusFavoritosProvider);
  if (estado is! FavoritosProntos) return null;
  final (:filtro, :demonstracao, :centro) = ref.watch(
    contextoFavoritosProvider,
  );
  return favoritosVisiveis(
    estado.todos,
    filtro: filtro,
    demonstracao: demonstracao,
    centro: centro,
  );
});

/// Os ids dos que a tela pode mostrar. Vazio enquanto não dá para saber.
final idsFavoritosProvider = Provider<Set<String>>(
  (ref) => {...?ref.watch(favoritosVisiveisProvider)?.map((f) => f.ponto.id)},
);

sealed class EstadoFavoritos {
  const EstadoFavoritos();
}

final class FavoritosCarregando extends EstadoFavoritos {
  const FavoritosCarregando();
}

final class FavoritosIndisponiveis extends EstadoFavoritos {
  const FavoritosIndisponiveis(this.falha);

  final Falha falha;
}

final class FavoritosProntos extends EstadoFavoritos {
  const FavoritosProntos(this.todos);

  /// Inclui os escondidos. Para mostrar, use [favoritosVisiveisProvider].
  final List<Favorito> todos;

  bool tem(ChaveLugar chave) => todos.any((f) => f.chave == chave);
}

/// Muda na hora e volta atrás se não der para gravar.
final class MeusFavoritos extends Notifier<EstadoFavoritos> {
  /// Uma mudança por vez, depois da leitura, para uma não apagar a outra.
  Future<void> _fila = Future.value();

  @override
  EstadoFavoritos build() {
    // O estado inicial precisa existir antes de a leitura mudá-lo
    _fila = Future.microtask(_ler);
    return const FavoritosCarregando();
  }

  /// Completa depois da leitura e das mudanças em andamento.
  Future<void> pronto() => _fila;

  Future<void> tentarDeNovo() {
    state = const FavoritosCarregando();
    return _fila = _fila.then((_) => _ler());
  }

  Future<Result<void>> adicionar(
    PontoInteresse lugar, {
    required bool ficticio,
  }) {
    final novo = Favorito(lugar, ficticio: ficticio);
    return _mudar(
      (atuais) => [...atuais.where((f) => f.chave != novo.chave), novo],
    );
  }

  Future<Result<void>> tirar(ChaveLugar chave) =>
      _mudar((atuais) => [...atuais.where((f) => f.chave != chave)]);

  Future<Result<void>> _mudar(List<Favorito> Function(List<Favorito>) mudanca) {
    final resultado = _fila.then((_) async {
      final antes = state;
      // Sem ter lido, gravar apagaria o que está no aparelho
      if (antes is! FavoritosProntos) {
        return Erro<void>(switch (antes) {
          FavoritosIndisponiveis(:final falha) => falha,
          _ => FalhaFavoritos(
            tr(
              "Your favorites aren't available right now.",
              'Seus favoritos não estão disponíveis agora.',
            ),
          ),
        });
      }
      final novos = mudanca(antes.todos);
      state = FavoritosProntos(novos);
      var gravou = false;
      try {
        final resposta = await ref
            .read(repositorioFavoritosProvider)
            .gravar(novos);
        gravou = resposta is Ok;
        return resposta;
      } finally {
        if (!gravou && ref.mounted) state = antes;
      }
    });
    // Uma gravação que quebrou não pode travar as próximas
    _fila = resultado.then<void>((_) {}, onError: (_) {});
    return resultado;
  }

  Future<void> _ler() async {
    final lidos = await ref.read(repositorioFavoritosProvider).ler();
    if (!ref.mounted) return;
    state = switch (lidos) {
      Ok(:final valor) => FavoritosProntos(valor),
      Erro(:final falha) => FavoritosIndisponiveis(falha),
    };
  }
}

/// Por que o último toque no coração não valeu. Some quando o painel fecha.
final coracaoProvider = NotifierProvider.autoDispose<Coracao, Falha?>(
  Coracao.new,
);

final class Coracao extends Notifier<Falha?> {
  @override
  Falha? build() => null;

  /// [favorito] é como o lugar deve ficar.
  Future<void> marcar(
    PontoInteresse lugar, {
    required bool ficticio,
    required bool favorito,
  }) async {
    final favoritos = ref.read(meusFavoritosProvider.notifier);
    state = null;
    final resultado = favorito
        ? await favoritos.adicionar(lugar, ficticio: ficticio)
        : await favoritos.tirar(chaveDoLugar(lugar, ficticio: ficticio));
    if (!ref.mounted) return;
    state = switch (resultado) {
      Ok() => null,
      Erro(:final falha) => falha,
    };
  }
}
