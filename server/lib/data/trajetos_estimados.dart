import '../domain/coordenada.dart';
import '../domain/planejador.dart';

/// Pela distância, sem rede. Serve para ir a pé e quando a fonte do trajeto
/// falha ou não foi ligada.
final class TrajetosEstimados implements Trajetos {
  const TrajetosEstimados(this.modo);

  final Transporte modo;

  @override
  Future<Trajeto?> entre(
    Coordenada de,
    Coordenada para,
    DateTime hora, {
    required bool saindo,
  }) async {
    // Ruas dão mais volta que a linha reta
    final metros = de.distanciaAte(para) * 1.3;
    final minutos = switch (modo) {
      Transporte.aPe => metros / 75,
      // Cerca de 20 km/h na cidade, mais estacionar
      Transporte.carro => metros / 330 + 5,
      Transporte.publico => metros / 220 + 12,
    };
    final duracao = Duration(minutes: minutos.ceil());
    return Trajeto(
      modo: modo,
      saida: saindo ? hora : hora.subtract(duracao),
      chegada: saindo ? hora.add(duracao) : hora,
      estimado: true,
    );
  }
}
