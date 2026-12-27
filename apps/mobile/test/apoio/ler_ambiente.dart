import 'dart:io';

import 'package:kairos/core/configuracao.dart';
import 'package:kairos/core/result.dart';

/// Escreve a configuração recebida por `--define`, um valor por linha.
/// Roda em outro processo, porque os valores são fixados na compilação.
void main() => stdout.write(switch (Configuracao.doAmbiente()) {
  Ok(:final valor) => [valor.demo, valor.apiUrl, valor.tileUrl].join('\n'),
  Erro(:final falha) => 'falha: ${falha.mensagem}',
});
