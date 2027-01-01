import 'dart:math' as math;

import 'package:kairos/features/mapa/domain/ponto_interesse.dart';

import 'plano.dart';
import 'roteiro.dart';
import 'surpresa.dart';

typedef Visita = ({PontoInteresse lugar, DateTime chegada, DateTime saida});

/// Um roteiro da conversa, feito pelas regras do app ou pela inteligência
/// artificial, com o que é preciso para refazê-lo em outro dia.
final class RoteiroSugerido {
  const RoteiroSugerido({
    required this.visitas,
    required this.transporte,
    required this.tipos,
    required this.km,
    this.favoritos,
    this.surpresa = false,
  });

  RoteiroSugerido.dasRegras(
    List<Parada> paradas,
    PreferenciasRoteiro pedido, {
    this.favoritos,
  }) : surpresa = false,
       visitas = [
         for (final p in paradas)
           (lugar: p.lugar, chegada: p.chegada, saida: p.saida),
       ],
       transporte = Transporte.aPe,
       tipos = pedido.tipos,
       km = pedido.km;

  /// O pedido foi em texto livre: os tipos são os das paradas escolhidas.
  RoteiroSugerido.doPlano(Plano plano)
    : surpresa = false,
      visitas = [
        for (final p in plano.paradas)
          (lugar: p.lugar, chegada: p.chegada, saida: p.saida),
      ],
      transporte = plano.paradas
          .map((p) => p.trajeto.modo)
          // Trecho curto é sempre a pé, qualquer que seja a escolha
          .firstWhere((m) => m != Transporte.aPe, orElse: () => Transporte.aPe),
      tipos = {for (final p in plano.paradas) p.lugar.categoria},
      km = math.max(3, _alcance(plano)),
      favoritos = plano.favoritos?.resposta;

  /// Refeito em outro dia, continua nos mesmos tipos e sem favoritos.
  RoteiroSugerido.daSurpresa(Surpresa s)
    : surpresa = true,
      visitas = [
        for (final p in s.paradas)
          (lugar: p.lugar, chegada: p.chegada, saida: p.saida),
      ],
      transporte = s.transporte,
      tipos = {for (final p in s.paradas) p.lugar.categoria},
      km = s.km,
      favoritos = false;

  /// Veio do "Me surpreenda": a pessoa só o escolhe se o agendar, e nenhum
  /// lugar conhecido entra nele.
  final bool surpresa;

  /// Nunca vazia num roteiro que se possa agendar.
  final List<Visita> visitas;
  final Transporte transporte;

  /// Vazio aceita qualquer tipo.
  final Set<Categoria> tipos;

  /// Até onde procurar um lugar que substitua outro.
  final int km;

  /// Se a pessoa quis usar os favoritos dela. Nulo se ninguém perguntou.
  final bool? favoritos;

  static int _alcance(Plano plano) => plano.paradas.isEmpty
      ? 0
      : (plano.paradas
                    .map(
                      (p) => p.lugar.local.distanciaAte(
                        plano.paradas.first.lugar.local,
                      ),
                    )
                    .reduce(math.max) /
                1000)
            .ceil();
}
