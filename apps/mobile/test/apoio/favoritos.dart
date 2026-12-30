import 'dart:async';

import 'package:kairos/core/result.dart';
import 'package:kairos/features/favoritos/domain/favorito.dart';
import 'package:kairos/features/mapa/domain/coordenada.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'viagens.dart';

final class FavoritosFalsos implements RepositorioFavoritos {
  FavoritosFalsos([this.guardados = const []]);

  List<Favorito> guardados;

  /// Presente quando o aparelho não consegue ler nem gravar.
  Falha? falha;

  /// Segura as gravações até completar.
  Completer<void>? espera;

  /// Segura a leitura até completar.
  Completer<void>? leitura;

  @override
  Future<Result<List<Favorito>>> ler() async {
    await leitura?.future;
    return falha == null ? Ok(guardados) : Erro(falha!);
  }

  @override
  Future<Result<void>> gravar(List<Favorito> favoritos) async {
    await espera?.future;
    if (falha case final falha?) return Erro(falha);
    guardados = favoritos;
    return const Ok(null);
  }
}

/// No Rio, longe de onde os testes começam.
final enseadaFavorita = Favorito(enseada, ficticio: true);

/// Adulto e perto de onde os testes começam.
final clubeAdulto = Favorito(
  const PontoInteresse(
    id: 'demo-clube',
    nome: 'Clube Reservado',
    categoria: Categoria.balada,
    local: Coordenada(-23.5620, -46.6550),
    adulto: true,
  ),
  ficticio: true,
);
