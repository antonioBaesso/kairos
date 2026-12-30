import 'package:kairos/core/idioma.dart';

/// "300 m" ou "1,2 km".
String distanciaCurta(double metros) {
  final (valor, km) = _distancia(metros);
  return '$valor ${km ? 'km' : 'm'}';
}

/// "a 300 metros".
String distanciaFalada(double metros) {
  final (valor, km) = _distancia(metros);
  final plural = valor == '1' ? '' : 's';
  return tr(
    '$valor ${km ? 'kilometre' : 'metre'}$plural away',
    'a $valor ${km ? 'quilômetro' : 'metro'}$plural',
  );
}

(String, bool) _distancia(double metros) {
  final dezenas = (metros / 10).round() * 10;
  if (dezenas < 1000) return ('$dezenas', false);
  if (metros >= 9950) return ('${(metros / 1000).round()}', true);
  final km = (metros / 1000).toStringAsFixed(1);
  final curto = km.replaceAll('.0', '');
  return (tr(curto, curto.replaceAll('.', ',')), true);
}
