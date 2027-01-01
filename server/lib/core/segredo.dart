import 'dart:math';

/// 32 bytes de um gerador seguro, em hexadecimal.
String sortearSegredo([Random? acaso]) {
  final fonte = acaso ?? Random.secure();
  return [
    for (var i = 0; i < 32; i++)
      fonte.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Não revela, pelo tempo, quantos caracteres estão certos.
bool iguaisEmTempoFixo(String a, String b) {
  var diferenca = a.length ^ b.length;
  for (var i = 0; i < a.length && i < b.length; i++) {
    diferenca |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diferenca == 0;
}
