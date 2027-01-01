import 'package:kairos/features/mapa/domain/coordenada.dart';

import 'plano.dart';

/// Pela distância, com as contas do servidor. Trecho curto é sempre a pé.
({Transporte modo, int minutos}) trajetoEstimado(
  Coordenada de,
  Coordenada para,
  Transporte transporte,
) {
  final reta = de.distanciaAte(para);
  final modo = reta <= 900 ? Transporte.aPe : transporte;
  final (espera, porMinuto) = switch (modo) {
    Transporte.aPe => (0, 75),
    Transporte.publico => (12, 220),
    Transporte.carro => (5, 330),
  };
  // Ruas dão mais volta que a linha reta
  return (modo: modo, minutos: espera + (reta * 1.3 / porMinuto).ceil());
}
