import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/features/assistente/domain/assistente.dart';
import 'package:kairos/features/assistente/domain/favoritos_no_roteiro.dart';
import 'package:kairos/features/assistente/domain/roteiro.dart';
import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import '../../../apoio/falsos.dart';
import '../../../apoio/roteiros.dart';

void main() {
  test('entende o pedido explícito, nas duas línguas', () {
    for (final (frase, quer) in [
      ('Roteiro de 4 horas, use meus favoritos', true),
      ('monta um roteiro com os meus favoritos', true),
      ('não quero bar, usa meus favoritos', true),
      ('roteiro sem bar e com meus favoritos', true),
      ('não esqueça dos meus favoritos', true),
      ('não deixe de usar meus favoritos', true),
      ('não quero ficar sem meus favoritos', true),
      ('roteiro sem balada usando meus favoritos', true),
      ('sem pressa use meus favoritos', true),
      ('roteiro não muito longe usando meus favoritos', true),
      ('a no rush plan using my favorites', true),
      ('not too far using my favorites', true),
      ("don't forget my favorites", true),
      ('use meus lugares favoritos', true),
      ('usar favoritos', true),
      ('com favoritos', true),
      ('use favorites', true),
      ('include my favorite places', true),
      ('não quero usar os favoritos', false),
      ('não inclua nenhum dos meus favoritos', false),
      ('roteiro com bar e sem os meus favoritos', false),
      ('no favorites, please', false),
      ('not using my favorites', false),
      ('with my favorite bar', null),
      ('itinerary using my favorites', true),
      ('plan it with my favourites', true),
      ('roteiro sem favoritos', false),
      ('Roteiro hoje, não use meus favoritos', false),
      ("itinerary, don't use my favorites", false),
      ('itinerary without my favorites', false),
      ('roteiro com meu bar favorito', null),
      ('onde ficam meus favoritos?', null),
      ('roteiro de 4 horas', null),
    ]) {
      expect(querFavoritos(frase), quer, reason: frase);
    }
  });

  List<String> montar(
    List<PontoInteresse> lugares, {
    required bool? usar,
    Set<String> favoritos = const {'fav'},
    PreferenciasRoteiro p = const PreferenciasRoteiro(horas: 2),
  }) => [
    for (final x in montarRoteiro(
      p,
      Contexto(centro: ondeEstou, agora: noiteDeDomingo, lugares: lugares),
      favoritos: favoritos,
      usarFavoritos: usar,
    ))
      x.lugar.id,
  ];
  final perto = lugarAberto('perto', Categoria.bar);
  final longe = lugarAberto('fav', Categoria.bar, passo: 12);

  test('usar: o favorito passa na frente de um lugar mais perto', () {
    expect(montar([perto, longe], usar: null).first, 'perto');
    expect(montar([perto, longe], usar: true).first, 'fav');
  });

  test('usar: garante o único favorito que fecha cedo', () {
    // Passar antes no de perto deixaria o favorito para depois de fechar
    final fecha = lugarAberto('fav', Categoria.bar, fecha: 22, passo: 12);
    expect(montar([perto, fecha], usar: true), contains('fav'));
  });

  test('usar: fechado, longe ou de outro tipo, sai vazio', () {
    final fechado = lugarAberto('fav', Categoria.bar, fecha: 18);
    expect(montar([perto, fechado], usar: true), isEmpty);
    expect(
      montar([perto, lugarAberto('fav', Categoria.bar, passo: 30)], usar: true),
      isEmpty,
    );
    expect(
      montar(
        [perto, longe],
        usar: true,
        p: const PreferenciasRoteiro(tipos: {Categoria.cinema}),
      ),
      isEmpty,
    );
  });

  test('não usar: o favorito fica de fora, mesmo sendo o único', () {
    expect(montar([perto, longe], usar: false), ['perto']);
    expect(montar([longe], usar: false), isEmpty);
  });
}
