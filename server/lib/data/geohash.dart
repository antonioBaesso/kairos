import '../domain/coordenada.dart';

const _letras = '0123456789bcdefghjkmnpqrstuvwxyz';

/// Código da região em que o ponto está; com 7 letras, uns 150 metros.
String geohash(Coordenada c, {int letras = 7}) {
  var (sul, norte, oeste, leste) = (-90.0, 90.0, -180.0, 180.0);
  final codigo = StringBuffer();
  var horizontal = true;
  for (var i = 0; i < letras; i++) {
    var indice = 0;
    for (var bit = 0; bit < 5; bit++) {
      final bool acima;
      if (horizontal) {
        final meio = (oeste + leste) / 2;
        acima = c.lng >= meio;
        acima ? oeste = meio : leste = meio;
      } else {
        final meio = (sul + norte) / 2;
        acima = c.lat >= meio;
        acima ? sul = meio : norte = meio;
      }
      indice = indice * 2 + (acima ? 1 : 0);
      horizontal = !horizontal;
    }
    codigo.write(_letras[indice]);
  }
  return '$codigo';
}
