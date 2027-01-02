import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/idioma.dart';
import 'package:kairos/features/assistente/application/conversa.dart';
import 'package:kairos/features/assistente/application/memoria.dart';
import 'package:kairos/features/assistente/domain/perfil.dart';
import 'package:kairos/features/favoritos/application/meus_favoritos.dart';
import 'package:kairos/features/lembretes/application/lembretes.dart';
import 'package:kairos/features/mapa/application/busca_cidades.dart';
import 'package:kairos/features/mapa/application/local_atual.dart';
import 'package:kairos/features/mapa/application/lugares_no_mapa.dart';
import 'package:kairos/features/mapa/application/lugares_visiveis.dart';
import 'package:kairos/features/roteiros/application/meus_roteiros.dart';
import 'package:kairos/features/visitados/application/meus_visitados.dart';
import 'package:kairos/features/widget_inicial/application/manter_widget.dart';

/// O que o assistente precisa saber do mapa.
NoMapa noMapa(Ref ref) {
  final (centro, cidade) = switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final centro, :final cidade) => (centro, cidade?.nome),
    _ => (null, null),
  };
  final dados = ref.watch(lugaresSugeridosProvider);
  return (
    centro: centro,
    cidade: cidade,
    lugares: dados?.lugares ?? const [],
    demonstracao: dados?.demonstracao ?? false,
  );
}

/// A cidade da lista mais perto da escolhida. Ver um favorito ou um lugar de
/// viagem no mapa também é "escolher", mas com o nome do lugar. Longe de todas,
/// esse nome não é guardado: ele pode ser íntimo.
String? cidadeDoTransporte(Ref ref) {
  final escolhida = switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final cidade) => cidade,
    _ => null,
  };
  if (escolhida == null) return null;
  final perto = minBy(
    ref.read(repositorioCidadesProvider).buscar(''),
    (c) => c.centro.distanciaAte(escolhida.centro),
  );
  return perto != null &&
          perto.centro.distanciaAte(escolhida.centro) <= _raioDaCidade
      ? perto.nome
      : tr('other places', 'outros lugares');
}

const _raioDaCidade = 30000;

bool demonstracaoNoMapa(Ref ref) =>
    ref.watch(configuracaoProvider).demo ||
    switch (ref.watch(lugaresNoMapaProvider)) {
      LugaresProntos(:final dados) => dados.demonstracao,
      _ => false,
    };

/// O que os roteiros marcados precisam saber do resto do app.
ContextoRoteiros contextoRoteiros(Ref ref) => (
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: demonstracaoNoMapa(ref),
  cidade: switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final cidade) => cidade,
    _ => null,
  },
  noMapa: ref.watch(lugaresSugeridosProvider)?.lugares ?? const [],
  gosto: (lugar) => Perfil.de(ref.read(memoriaProvider)).com(lugar)?.nota,
);

/// O que o widget da tela inicial precisa saber do resto do app.
ContextoDoWidget contextoDoWidget(Ref ref) => (
  roteiros: switch (ref.watch(meusRoteirosProvider)) {
    RoteirosCarregando() => null,
    RoteirosIndisponiveis() => const [],
    RoteirosProntos() => ref.watch(roteirosVisiveisProvider),
  },
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: demonstracaoNoMapa(ref),
);

/// O que os favoritos precisam saber do resto do app.
ContextoFavoritos contextoFavoritos(Ref ref) => (
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: demonstracaoNoMapa(ref),
  centro: switch (ref.watch(localAtualProvider)) {
    LocalPronto(:final centro) => centro,
    _ => null,
  },
);

/// O que o histórico de visitas precisa saber do resto do app.
ContextoVisitados contextoVisitados(Ref ref) => (
  filtro: ref.watch(filtroLugaresProvider),
  demonstracao: demonstracaoNoMapa(ref),
);

/// O que os lembretes precisam saber do resto do app.
ContextoDosLembretes contextoDosLembretes(Ref ref) => (
  roteiros: switch (ref.watch(meusRoteirosProvider)) {
    RoteirosProntos() => ref.watch(roteirosVisiveisProvider),
    // Sem ler, os que já estão marcados continuam valendo
    _ => null,
  },
  filtro: ref.watch(filtroLugaresProvider),
);
