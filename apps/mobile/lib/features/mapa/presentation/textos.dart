import '../domain/horario.dart';
import '../domain/ponto_interesse.dart';

/// "300 m" ou "1,2 km".
String distanciaCurta(double metros) {
  final (valor, km) = _distancia(metros);
  return '$valor ${km ? 'km' : 'm'}';
}

String _distanciaFalada(double metros) {
  final (valor, km) = _distancia(metros);
  final unidade = km ? 'quilômetro' : 'metro';
  return 'a $valor $unidade${valor == '1' ? '' : 's'}';
}

(String, bool) _distancia(double metros) {
  final dezenas = (metros / 10).round() * 10;
  if (dezenas < 1000) return ('$dezenas', false);
  if (metros >= 9950) return ('${(metros / 1000).round()}', true);
  final km = (metros / 1000).toStringAsFixed(1);
  return (km.replaceAll('.0', '').replaceAll('.', ','), true);
}

/// O que o leitor de tela diz: "Bar do Zé, bar, a 300 metros, aberto".
String lugarFalado(PontoInteresse lugar, double metros, DateTime agora) => [
  lugar.nome,
  lugar.categoria.nome.toLowerCase(),
  _distanciaFalada(metros),
  switch (lugar.horario?.situacaoEm(agora)) {
    Aberto() => 'aberto',
    Fechado() => 'fechado',
    null => 'horário não informado',
  },
].join(', ');
